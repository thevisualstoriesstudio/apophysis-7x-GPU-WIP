unit D3D11FlameRenderer;

{
  Direct3D 11 Flame IFS Progressive Renderer
  Loads d3d11.dll and d3dcompiler_47.dll dynamically — no Winapi.D3D11 needed.

  Vtable indices verified against Windows SDK d3d11.h:
  - ID3D11Device inherits IUnknown directly (3 methods before own methods)
  - ID3D11DeviceContext inherits ID3D11DeviceChild (7 methods before own methods)

  HLSL cbuffer packing: float[N] arrays have each element padded to 16 bytes.
  We use float4 arrays throughout to avoid ambiguity.

  Histogram buffer: RWByteAddressBuffer (raw UAV) supports:
  - ClearUnorderedAccessViewUint for fast zero-fill
  - InterlockedAdd on 4-byte aligned byte offsets
}

interface

uses
  Windows, SysUtils, Classes, Math, Graphics,
  ControlPoint;

const
  MAX_GPU_XFORMS = 12;

type
  { Single row of an affine transform packed for HLSL float4 }
  TGPURow = packed record
    A, B, C, Pad: Single;
  end;

  { Per-xform weight+color packed into float4 (z,w unused) }
  TGPUWeightColor = packed record
    Weight, Color, P1, P2: Single;
  end;

  { Constant buffer uploaded to GPU — must match HLSL cbuffer exactly.
    Total: 16 + 192 + 192 + 192 = 592 bytes (multiple of 16) }
  TGPUFlameParams = packed record
    Width, Height, IterPerThread, NumXForms: Cardinal;    { 16 bytes }
    Row1:        array[0..MAX_GPU_XFORMS-1] of TGPURow;  { 192 bytes }
    Row2:        array[0..MAX_GPU_XFORMS-1] of TGPURow;  { 192 bytes }
    WeightColor: array[0..MAX_GPU_XFORMS-1] of TGPUWeightColor; { 192 bytes }
  end;

  TD3D11FlameRenderer = class
  private
    FDevice:    IUnknown;   { ID3D11Device }
    FContext:   IUnknown;   { ID3D11DeviceContext }
    FShader:    IUnknown;   { ID3D11ComputeShader }
    FHistBuf:   IUnknown;   { Raw UAV buffer (GPU) }
    FHistUAV:   IUnknown;   { UAV view of FHistBuf }
    FStageBuf:  IUnknown;   { Staging buffer (CPU readback) }
    FConstBuf:  IUnknown;   { Constant buffer }

    FInitialized:  Boolean;
    FWidth, FHeight: Integer;
    FDispatchGroups: Cardinal;
    FLastError: string;

    FD3D11Lib:    HMODULE;
    FCompilerLib: HMODULE;

    function LoadD3DLibraries: Boolean;
    function CreateD3D11Device: Boolean;
    function CompileFlameShader: Boolean;
    function CreateGPUBuffers(W, H: Integer): Boolean;

  public
    constructor Create;
    destructor Destroy; override;

    function Initialize: Boolean;
    function IsAvailable: Boolean;
    function LastError: string;

    function LoadFlameParams(const CP: TControlPoint; W, H: Integer): Boolean;
    procedure DispatchBatch;
    function  GetCurrentBitmap(W, H: Integer): TBitmap;
    procedure ResetHistogram;
    procedure Stop;
  end;

implementation

{ ============================================================
  HLSL Compute Shader — RWByteAddressBuffer raw UAV
  Uses float4 WeightColor to avoid cbuffer packing surprises.
  256 threads/group, each runs IterPerThread IFS iterations.
  ============================================================ }
const
  FLAME_HLSL: AnsiString =
    'cbuffer FlameParams : register(b0) {'#13#10 +
    '  uint   Width;'#13#10 +
    '  uint   Height;'#13#10 +
    '  uint   IterPerThread;'#13#10 +
    '  uint   NumXForms;'#13#10 +
    '  float4 Row1[12];'#13#10 +
    '  float4 Row2[12];'#13#10 +
    '  float4 WeightColor[12];'#13#10 +
    '}'#13#10 +
    'RWByteAddressBuffer Histogram : register(u0);'#13#10 +
    ''#13#10 +
    'uint XS(inout uint s){'#13#10 +
    '  s^=s<<13u; s^=s>>17u; s^=s<<5u; return s;'#13#10 +
    '}'#13#10 +
    'float RF(inout uint s){'#13#10 +
    '  return float(XS(s)&0x7FFFFFFFu)*4.6566129e-10f;'#13#10 +
    '}'#13#10 +
    '[numthreads(256,1,1)]'#13#10 +
    'void CSMain(uint3 tid:SV_DispatchThreadID){'#13#10 +
    '  uint s=tid.x*2654435761u+1013904223u;'#13#10 +
    '  float x=RF(s)*2.0f-1.0f, y=RF(s)*2.0f-1.0f, c=RF(s);'#13#10 +
    '  float cumW[12]; float tot=0.0f;'#13#10 +
    '  for(uint j=0u;j<NumXForms;j++){tot+=WeightColor[j].x; cumW[j]=tot;}'#13#10 +
    '  if(tot<1e-10f) return;'#13#10 +
    '  for(uint j=0u;j<NumXForms;j++) cumW[j]/=tot;'#13#10 +
    '  uint t=0u; float r, nx, ny;'#13#10 +
    '  for(uint w=0u;w<20u;w++){'#13#10 +
    '    r=RF(s); t=0u;'#13#10 +
    '    for(uint j=0u;j<NumXForms;j++){if(r<=cumW[j]){t=j;break;}}'#13#10 +
    '    nx=Row1[t].x*x+Row1[t].y*y+Row1[t].z;'#13#10 +
    '    ny=Row2[t].x*x+Row2[t].y*y+Row2[t].z;'#13#10 +
    '    x=nx; y=ny; c=(c+WeightColor[t].y)*0.5f;'#13#10 +
    '  }'#13#10 +
    '  for(uint i=0u;i<IterPerThread;i++){'#13#10 +
    '    r=RF(s); t=0u;'#13#10 +
    '    for(uint j=0u;j<NumXForms;j++){if(r<=cumW[j]){t=j;break;}}'#13#10 +
    '    nx=Row1[t].x*x+Row1[t].y*y+Row1[t].z;'#13#10 +
    '    ny=Row2[t].x*x+Row2[t].y*y+Row2[t].z;'#13#10 +
    '    x=nx; y=ny; c=(c+WeightColor[t].y)*0.5f;'#13#10 +
    '    float px=(x*0.5f+0.5f)*float(Width);'#13#10 +
    '    float py=(y*0.5f+0.5f)*float(Height);'#13#10 +
    '    int ix=int(px); int iy=int(py);'#13#10 +
    '    if(ix>=0&&ix<int(Width)&&iy>=0&&iy<int(Height)){'#13#10 +
    '      uint ba=(uint(iy)*Width+uint(ix))*16u;'#13#10 +
    '      uint ci=uint(c*255.5f);'#13#10 +
    '      Histogram.InterlockedAdd(ba+0u, ci);'#13#10 +
    '      Histogram.InterlockedAdd(ba+4u, 255u-ci);'#13#10 +
    '      Histogram.InterlockedAdd(ba+8u, 128u);'#13#10 +
    '      Histogram.InterlockedAdd(ba+12u, 1u);'#13#10 +
    '    }'#13#10 +
    '  }'#13#10 +
    '}'#13#10;

{ ============================================================
  D3D11 COM vtable indices (from Windows SDK d3d11.h)

  ID3D11Device extends IUnknown directly:
    0=QI  1=AddRef  2=Release  then Device methods at 3+

  ID3D11DeviceContext extends ID3D11DeviceChild which extends IUnknown:
    0=QI  1=AddRef  2=Release  3=GetDevice  4=GetPrivateData
    5=SetPrivateData  6=SetPrivateDataInterface  then Context methods at 7+
  ============================================================ }
const
  { ID3D11Device method offsets (after IUnknown 0,1,2) }
  DEV_CreateBuffer              = 3;   { CreateBuffer }
  DEV_CreateUnorderedAccessView = 8;   { CreateUnorderedAccessView }
  DEV_CreateComputeShader       = 18;  { CreateComputeShader }

  { ID3D11DeviceContext method offsets (after IUnknown+DeviceChild = 0..6) }
  CTX_Map                          = 14;  { Map }
  CTX_Unmap                        = 15;  { Unmap }
  CTX_UpdateSubresource            = 48;  { UpdateSubresource }
  CTX_CopyResource                 = 47;  { CopyResource }
  CTX_ClearUnorderedAccessViewUint = 51;  { ClearUnorderedAccessViewUint }
  CTX_Dispatch                     = 41;  { Dispatch }
  CTX_CSSetShaderResources         = 67;  { CSSetShaderResources }
  CTX_CSSetUnorderedAccessViews    = 68;  { CSSetUnorderedAccessViews }
  CTX_CSSetShader                  = 69;  { CSSetShader }
  CTX_CSSetSamplers                = 70;  { CSSetSamplers }
  CTX_CSSetConstantBuffers         = 71;  { CSSetConstantBuffers }
  CTX_ClearState                   = 110; { ClearState }
  CTX_Flush                        = 111; { Flush }

{ D3D11 / DXGI constants }
const
  D3D_DRIVER_TYPE_HARDWARE           = 1;
  D3D11_SDK_VERSION                  = 7;
  D3D_FEATURE_LEVEL_11_0             = $B000;
  D3D11_USAGE_DEFAULT                = 0;
  D3D11_USAGE_STAGING                = 3;
  D3D11_BIND_UNORDERED_ACCESS        = $80;
  D3D11_BIND_CONSTANT_BUFFER         = $4;
  D3D11_CPU_ACCESS_READ              = $20000;
  D3D11_RESOURCE_MISC_BUFFER_ALLOW_RAW_VIEWS = $20;
  D3D11_UAV_DIMENSION_BUFFER         = 1;
  D3D11_BUFFER_UAV_FLAG_RAW          = $1;
  D3D11_MAP_READ                     = 1;
  DXGI_FORMAT_UNKNOWN                = 0;
  DXGI_FORMAT_R32_TYPELESS           = 39;
  D3DCOMPILE_OPTIMIZATION_LEVEL0     = $4000;

type
  { D3D11 buffer description }
  TD3D11BufDesc = packed record
    ByteWidth, Usage, BindFlags, CPUAccessFlags, MiscFlags, StructureByteStride: Cardinal;
  end;

  { D3D11 UAV buffer description (for use in D3D11_UNORDERED_ACCESS_VIEW_DESC) }
  TD3D11UAVBufDesc = packed record
    Format, ViewDimension, FirstElement, NumElements, Flags, Pad: Cardinal;
  end;

  { D3D11 mapped subresource }
  TD3D11Mapped = packed record
    pData: Pointer;
    RowPitch, DepthPitch: Cardinal;
  end;

  { VTable pointer array helper }
  PVTable = ^TVTable;
  TVTable = array[0..1023] of Pointer;

  { D3D11CreateDevice function pointer }
  TFnD3D11Create = function(
    pAdapter: Pointer; DriverType, Software, Flags: Cardinal;
    pFeatureLevels: PCardinal; FeatureLevels, SDKVersion: Cardinal;
    out ppDevice: IUnknown; pFeatureLevel: PCardinal;
    out ppContext: IUnknown): HResult; stdcall;

  { D3DCompile function pointer }
  TFnD3DCompile = function(
    pSrc: PAnsiChar; SrcSize: NativeUInt; pName: PAnsiChar;
    pDefines, pInclude: Pointer; pEntry, pTarget: PAnsiChar;
    Flags1, Flags2: Cardinal;
    out ppCode: IUnknown; out ppErrors: IUnknown): HResult; stdcall;

{ Inline VTable helpers }
function VP(Intf: IUnknown; Idx: Integer): Pointer; inline;
begin
  Result := PVTable(Pointer(Intf)^)^[Idx];
end;

{ ============================================================
  TD3D11FlameRenderer
  ============================================================ }

constructor TD3D11FlameRenderer.Create;
begin
  inherited;
  FInitialized  := False;
  FDispatchGroups := 32;
  FLastError := '';
end;

destructor TD3D11FlameRenderer.Destroy;
begin
  Stop;
  FShader   := nil;  FHistUAV  := nil;
  FHistBuf  := nil;  FStageBuf := nil;
  FConstBuf := nil;  FContext  := nil;
  FDevice   := nil;
  if FCompilerLib <> 0 then FreeLibrary(FCompilerLib);
  if FD3D11Lib    <> 0 then FreeLibrary(FD3D11Lib);
  inherited;
end;

procedure TD3D11FlameRenderer.Stop;
type
  TContextCall = procedure(Self: Pointer); stdcall;
begin
  if Assigned(FContext) then
  begin
    TContextCall(VP(FContext, CTX_ClearState))(Pointer(FContext));
    TContextCall(VP(FContext, CTX_Flush))(Pointer(FContext));
  end;
end;

function TD3D11FlameRenderer.LoadD3DLibraries: Boolean;
begin
  if FD3D11Lib = 0 then
    FD3D11Lib := LoadLibrary('d3d11.dll');
  if FD3D11Lib = 0 then
  begin
    FLastError := 'Unable to load d3d11.dll';
    Result := False;
    Exit;
  end;

  if FCompilerLib = 0 then
  begin
    FCompilerLib := LoadLibrary('d3dcompiler_47.dll');
    if FCompilerLib = 0 then FCompilerLib := LoadLibrary('d3dcompiler_46.dll');
    if FCompilerLib = 0 then FCompilerLib := LoadLibrary('d3dcompiler_43.dll');
  end;

  if FCompilerLib = 0 then
    FLastError := 'Unable to load d3dcompiler_47/46/43.dll';
  Result := (FCompilerLib <> 0);
end;

function TD3D11FlameRenderer.CreateD3D11Device: Boolean;
var
  Fn: TFnD3D11Create;
  FeatureLevel, RequestLevel: Cardinal;
begin
  if Assigned(FDevice) and Assigned(FContext) then
  begin
    Result := True;
    Exit;
  end;
  Result := False;
  Fn := TFnD3D11Create(GetProcAddress(FD3D11Lib, 'D3D11CreateDevice'));
  if not Assigned(Fn) then
  begin
    FLastError := 'D3D11CreateDevice entry point not found';
    Exit;
  end;

  RequestLevel := D3D_FEATURE_LEVEL_11_0;
  Result := Fn(nil, D3D_DRIVER_TYPE_HARDWARE, 0, 0,
               @RequestLevel, 1, D3D11_SDK_VERSION,
               FDevice, @FeatureLevel, FContext) = 0;
  if not Result then
    FLastError := 'D3D11CreateDevice failed for hardware adapter';
end;

function TD3D11FlameRenderer.CompileFlameShader: Boolean;
type
  TCreateCS = function(Self: Pointer; pBC: Pointer; BCLen: NativeUInt;
    pCL: Pointer; out ppCS: IUnknown): HResult; stdcall;
  TBlobPtr  = function(Self: Pointer): Pointer; stdcall;
  TBlobSize = function(Self: Pointer): NativeUInt; stdcall;
var
  Fn: TFnD3DCompile;
  Code, Err: IUnknown;
  HR: HResult;
  BC: Pointer; BSz: NativeUInt;
begin
  Result := False;
  Fn := TFnD3DCompile(GetProcAddress(FCompilerLib, 'D3DCompile'));
  if not Assigned(Fn) then
  begin
    FLastError := 'D3DCompile entry point not found';
    Exit;
  end;

  Code := nil; Err := nil;
  HR := Fn(PAnsiChar(FLAME_HLSL), Length(FLAME_HLSL), 'FlameShader',
           nil, nil, 'CSMain', 'cs_5_0',
           D3DCOMPILE_OPTIMIZATION_LEVEL0, 0, Code, Err);

  if HR <> 0 then
  begin
    if Assigned(Err) then
    begin
      FLastError := 'Compute shader compile failed: ' +
        string(AnsiString(PAnsiChar(TBlobPtr(VP(Err,3))(Pointer(Err)))));
      OutputDebugStringA(TBlobPtr(VP(Err,3))(Pointer(Err)));
    end
    else
      FLastError := 'Compute shader compile failed with HRESULT ' + IntToStr(HR);
    Exit;
  end;

  BC  := TBlobPtr(VP(Code,3))(Pointer(Code));
  BSz := TBlobSize(VP(Code,4))(Pointer(Code));

  Result := TCreateCS(VP(FDevice, DEV_CreateComputeShader))(
    Pointer(FDevice), BC, BSz, nil, FShader) = 0;
  if not Result then
    FLastError := 'CreateComputeShader failed';
end;

function TD3D11FlameRenderer.CreateGPUBuffers(W, H: Integer): Boolean;
type
  TCreateBuf = function(Self: Pointer; pDesc, pInitData: Pointer;
    out ppBuf: IUnknown): HResult; stdcall;
  TCreateUAV = function(Self: Pointer; pResource, pDesc: Pointer;
    out ppUAV: IUnknown): HResult; stdcall;
var
  Bd: TD3D11BufDesc;
  Ud: TD3D11UAVBufDesc;
  NElems: Cardinal;
begin
  Result := False;
  NElems := Cardinal(W) * Cardinal(H) * 4;  { 4 uints per pixel }

  { --- Raw histogram UAV buffer --- }
  FillChar(Bd, SizeOf(Bd), 0);
  Bd.ByteWidth      := NElems * SizeOf(Cardinal);
  Bd.Usage          := D3D11_USAGE_DEFAULT;
  Bd.BindFlags      := D3D11_BIND_UNORDERED_ACCESS;
  Bd.MiscFlags      := D3D11_RESOURCE_MISC_BUFFER_ALLOW_RAW_VIEWS;
  if TCreateBuf(VP(FDevice, DEV_CreateBuffer))(
       Pointer(FDevice), @Bd, nil, FHistBuf) <> 0 then
  begin
    FLastError := 'CreateBuffer failed for histogram buffer';
    Exit;
  end;

  FillChar(Ud, SizeOf(Ud), 0);
  Ud.Format      := DXGI_FORMAT_R32_TYPELESS;
  Ud.ViewDimension := D3D11_UAV_DIMENSION_BUFFER;
  Ud.NumElements := NElems;
  Ud.Flags       := D3D11_BUFFER_UAV_FLAG_RAW;
  if TCreateUAV(VP(FDevice, DEV_CreateUnorderedAccessView))(
       Pointer(FDevice), Pointer(FHistBuf), @Ud, FHistUAV) <> 0 then
  begin
    FLastError := 'CreateUnorderedAccessView failed for histogram buffer';
    Exit;
  end;

  { --- Staging buffer for CPU readback --- }
  FillChar(Bd, SizeOf(Bd), 0);
  Bd.ByteWidth      := NElems * SizeOf(Cardinal);
  Bd.Usage          := D3D11_USAGE_STAGING;
  Bd.CPUAccessFlags := D3D11_CPU_ACCESS_READ;
  if TCreateBuf(VP(FDevice, DEV_CreateBuffer))(
       Pointer(FDevice), @Bd, nil, FStageBuf) <> 0 then
  begin
    FLastError := 'CreateBuffer failed for staging buffer';
    Exit;
  end;

  { --- Constant buffer (592 bytes, multiple of 16) --- }
  FillChar(Bd, SizeOf(Bd), 0);
  Bd.ByteWidth  := SizeOf(TGPUFlameParams);
  Bd.Usage      := D3D11_USAGE_DEFAULT;
  Bd.BindFlags  := D3D11_BIND_CONSTANT_BUFFER;
  if TCreateBuf(VP(FDevice, DEV_CreateBuffer))(
       Pointer(FDevice), @Bd, nil, FConstBuf) <> 0 then
  begin
    FLastError := 'CreateBuffer failed for constant buffer';
    Exit;
  end;

  FWidth := W;  FHeight := H;
  Result := True;
end;

function TD3D11FlameRenderer.Initialize: Boolean;
begin
  Result := False;
  if FInitialized then begin Result := True; Exit; end;
  FLastError := '';
  try
    if not LoadD3DLibraries then Exit;
    if not CreateD3D11Device then Exit;
    if not CompileFlameShader then Exit;
    FInitialized := True;
    Result := True;
  except
    on E: Exception do
    begin
      FLastError := 'Initialize exception: ' + E.Message;
      Result := False;
    end;
  end;
end;

function TD3D11FlameRenderer.IsAvailable: Boolean;
begin
  Result := FInitialized;
end;

function TD3D11FlameRenderer.LastError: string;
begin
  Result := FLastError;
end;

function TD3D11FlameRenderer.LoadFlameParams(const CP: TControlPoint; W, H: Integer): Boolean;
type
  TUpdSub = procedure(Self: Pointer; pDst: Pointer; Sub: Cardinal;
    pBox, pSrc: Pointer; RowPitch, DepthPitch: Cardinal); stdcall;
var
  P: TGPUFlameParams;
  i, N: Integer;
  Tot: Double;
begin
  Result := False;
  if not FInitialized or not Assigned(FContext) then
  begin
    FLastError := 'D3D11 renderer is not initialized';
    Exit;
  end;

  if (FWidth <> W) or (FHeight <> H) or not Assigned(FHistBuf) then
  begin
    FHistBuf := nil; FHistUAV := nil; FStageBuf := nil; FConstBuf := nil;
    if not CreateGPUBuffers(W, H) then Exit;
  end;

  FillChar(P, SizeOf(P), 0);
  P.Width := W;  P.Height := H;
  P.IterPerThread := 128;
  N := Min(CP.NumXForms, MAX_GPU_XFORMS);
  P.NumXForms := N;

  Tot := 0;
  for i := 0 to N-1 do Tot := Tot + CP.xform[i].density;
  if Tot < 1e-10 then Tot := 1;

  for i := 0 to N-1 do
  begin
    { c[0][0]=a c[1][0]=b c[2][0]=c (x' affine)
      c[0][1]=d c[1][1]=e c[2][1]=f (y' affine) }
    P.Row1[i].A := CP.xform[i].c[0][0];
    P.Row1[i].B := CP.xform[i].c[1][0];
    P.Row1[i].C := CP.xform[i].c[2][0];
    P.Row2[i].A := CP.xform[i].c[0][1];
    P.Row2[i].B := CP.xform[i].c[1][1];
    P.Row2[i].C := CP.xform[i].c[2][1];
    P.WeightColor[i].Weight := CP.xform[i].density / Tot;
    P.WeightColor[i].Color  := CP.xform[i].color;
  end;

  TUpdSub(VP(FContext, CTX_UpdateSubresource))(
    Pointer(FContext), Pointer(FConstBuf), 0, nil, @P, 0, 0);
  Result := True;
end;

procedure TD3D11FlameRenderer.ResetHistogram;
type
  TClearUAV = procedure(Self: Pointer; pUAV: Pointer; pVals: PCardinal); stdcall;
var
  Zeros: array[0..3] of Cardinal;
begin
  if not Assigned(FHistUAV) then Exit;
  FillChar(Zeros, SizeOf(Zeros), 0);
  TClearUAV(VP(FContext, CTX_ClearUnorderedAccessViewUint))(
    Pointer(FContext), Pointer(FHistUAV), @Zeros[0]);
end;

procedure TD3D11FlameRenderer.DispatchBatch;
type
  TCSSetShader = procedure(Self, pCS, ppCI: Pointer; NumCI: Cardinal); stdcall;
  TCSSetCBs    = procedure(Self: Pointer; Slot, Num: Cardinal; ppCBs: PPointer); stdcall;
  TCSSetUAVs   = procedure(Self: Pointer; Slot, Num: Cardinal; ppUAVs: PPointer; pCounts: PCardinal); stdcall;
  TDispatch    = procedure(Self: Pointer; X, Y, Z: Cardinal); stdcall;
var
  CBPtr, UAVPtr: Pointer;
  Init: Cardinal;
begin
  if not FInitialized or not Assigned(FShader) or
     not Assigned(FConstBuf) or not Assigned(FHistUAV) then Exit;

  CBPtr  := Pointer(FConstBuf);
  UAVPtr := Pointer(FHistUAV);
  Init   := $FFFFFFFF;

  TCSSetShader(VP(FContext, CTX_CSSetShader))(Pointer(FContext), Pointer(FShader), nil, 0);
  TCSSetCBs(VP(FContext, CTX_CSSetConstantBuffers))(Pointer(FContext), 0, 1, @CBPtr);
  TCSSetUAVs(VP(FContext, CTX_CSSetUnorderedAccessViews))(Pointer(FContext), 0, 1, @UAVPtr, @Init);
  TDispatch(VP(FContext, CTX_Dispatch))(Pointer(FContext), FDispatchGroups, 1, 1);
end;

function TD3D11FlameRenderer.GetCurrentBitmap(W, H: Integer): TBitmap;
type
  TCopyRes = procedure(Self, pDst, pSrc: Pointer); stdcall;
  TMapFn   = function(Self, pRes: Pointer; Sub, MapType, Flags: Cardinal;
    out M: TD3D11Mapped): HResult; stdcall;
  TUnmap   = procedure(Self, pRes: Pointer; Sub: Cardinal); stdcall;
  PCardinalArray = ^TCardinalArray;
  TCardinalArray = array[0..MaxInt div SizeOf(Cardinal) - 1] of Cardinal;
var
  M: TD3D11Mapped;
  Src: PCardinalArray;
  x, y: Integer;
  Idx: Cardinal;
  R, G, B, N: Cardinal;
  Scale, LogN: Double;
  MaxN: Cardinal;
  SL: PByteArray;
  Bm: TBitmap;
begin
  Bm := TBitmap.Create;
  Bm.PixelFormat := pf24bit;
  Bm.Width := W;  Bm.Height := H;
  Bm.Canvas.Brush.Color := clBlack;
  Bm.Canvas.FillRect(Rect(0,0,W,H));
  Result := Bm;

  if not FInitialized or not Assigned(FStageBuf) or
     not Assigned(FHistBuf) or (FWidth <> W) or (FHeight <> H) then Exit;

  TCopyRes(VP(FContext, CTX_CopyResource))(
    Pointer(FContext), Pointer(FStageBuf), Pointer(FHistBuf));

  if TMapFn(VP(FContext, CTX_Map))(
       Pointer(FContext), Pointer(FStageBuf), 0, D3D11_MAP_READ, 0, M) <> 0 then Exit;

  Src := PCardinalArray(M.pData);
  if not Assigned(Src) then
  begin
    TUnmap(VP(FContext, CTX_Unmap))(Pointer(FContext), Pointer(FStageBuf), 0);
    Exit;
  end;

  { Find max sample count for log-density scale }
  MaxN := 1;
  for y := 0 to H-1 do
    for x := 0 to W-1 do
    begin
      N := Src^[(Cardinal(y) * Cardinal(W) + Cardinal(x)) * 4 + 3];
      if N > MaxN then MaxN := N;
    end;

  if MaxN > 1 then Scale := 255.0 / Ln(MaxN) else Scale := 0;

  for y := 0 to H-1 do
  begin
    SL := Bm.ScanLine[y];
    for x := 0 to W-1 do
    begin
      Idx := (Cardinal(y)*Cardinal(W)+Cardinal(x))*4;
      N := Src^[Idx + 3];
      if N > 0 then
      begin
        LogN := Ln(N) * Scale;
        R := Src^[Idx + 0];  G := Src^[Idx + 1];  B := Src^[Idx + 2];
        SL[x*3+2] := Min(255, Round((R/N) * LogN / 255.0));
        SL[x*3+1] := Min(255, Round((G/N) * LogN / 255.0));
        SL[x*3+0] := Min(255, Round((B/N) * LogN / 255.0));
      end else
      begin
        SL[x*3+0] := 0;  SL[x*3+1] := 0;  SL[x*3+2] := 0;
      end;
    end;
  end;

  TUnmap(VP(FContext, CTX_Unmap))(Pointer(FContext), Pointer(FStageBuf), 0);
end;

end.
