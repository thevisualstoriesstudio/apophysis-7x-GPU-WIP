unit D3D11FlameRenderer;

{
  Direct3D 11 Flame IFS Progressive Renderer
  Self-contained - loads d3d11.dll and d3dcompiler_47.dll dynamically.
  No Winapi.D3D11 dependency required.

  Implements:
  - D3D11 device creation via dynamic loading
  - HLSL compute shader compilation (basic affine-only IFS)
  - Histogram UAV buffer accumulation
  - Log-density tone mapping readback to TBitmap
}

interface

uses
  Windows, SysUtils, Classes, Math, Graphics,
  ControlPoint;

const
  MAX_GPU_XFORMS = 12;

type
  { Per-transform GPU data - 128-bit aligned for HLSL cbuffer packing }
  TGPUXFormRow = packed record
    A, B, C: Single;   { affine row }
    Pad: Single;
  end;

  TGPUFlameParams = packed record
    Width:        Cardinal;
    Height:       Cardinal;
    IterPerThread:Cardinal;
    NumXForms:    Cardinal;
    { 12 transforms, each: row1(A,B,C,pad), row2(D,E,F,pad), weight, color, pad2 }
    Row1:  array[0..MAX_GPU_XFORMS-1] of TGPUXFormRow;
    Row2:  array[0..MAX_GPU_XFORMS-1] of TGPUXFormRow;
    Weight:array[0..MAX_GPU_XFORMS-1] of Single;
    Color: array[0..MAX_GPU_XFORMS-1] of Single;
  end;

  TD3D11FlameRenderer = class
  private
    { D3D11 interfaces stored as raw IUnknown + method dispatch via COM vtable }
    FDevice:    IUnknown;
    FContext:   IUnknown;
    FShader:    IUnknown;
    FHistBuf:   IUnknown;   { UAV buffer - GPU side }
    FHistUAV:   IUnknown;   { UAV view }
    FStageBuf:  IUnknown;   { Staging buffer - CPU readback }
    FConstBuf:  IUnknown;   { Constant buffer }

    FInitialized: Boolean;
    FWidth, FHeight: Integer;
    FDispatchGroups: Cardinal;

    { D3D11 DLL function pointers }
    FD3D11Lib:        HMODULE;
    FCompilerLib:     HMODULE;

    function LoadD3DLibraries: Boolean;
    function CreateD3D11Device: Boolean;
    function CompileFlameShader: Boolean;
    function CreateGPUBuffers(W, H: Integer): Boolean;

  public
    constructor Create;
    destructor Destroy; override;

    function Initialize: Boolean;
    function IsAvailable: Boolean;

    procedure LoadFlameParams(const CP: TControlPoint; W, H: Integer);
    procedure DispatchBatch;
    function  GetCurrentBitmap(W, H: Integer): TBitmap;
    procedure ResetHistogram;
  end;

implementation

{ ============================================================
  HLSL Compute Shader Source (embedded as string constant)
  Basic IFS: affine transforms only, no variations.
  256 threads per group, each runs IterPerThread iterations.
  ============================================================ }
const
  FLAME_SHADER_HLSL: AnsiString =
    'cbuffer FlameParams : register(b0) {'#13#10 +
    '  uint   Width;'#13#10 +
    '  uint   Height;'#13#10 +
    '  uint   IterPerThread;'#13#10 +
    '  uint   NumXForms;'#13#10 +
    '  float4 Row1[12];'#13#10 +   { a, b, c, pad }
    '  float4 Row2[12];'#13#10 +   { d, e, f, pad }
    '  float  Weight[12];'#13#10 +
    '  float  Color[12];'#13#10 +
    '}'#13#10 +
    'RWBuffer<uint> Histogram : register(u0);'#13#10 +
    ''#13#10 +
    'uint XorShift(inout uint s) {'#13#10 +
    '  s ^= s << 13u; s ^= s >> 17u; s ^= s << 5u; return s;'#13#10 +
    '}'#13#10 +
    'float Randf(inout uint s) {'#13#10 +
    '  return float(XorShift(s) & 0x7FFFFFFFu) * 4.656613e-10f;'#13#10 +
    '}'#13#10 +
    ''#13#10 +
    '[numthreads(256,1,1)]'#13#10 +
    'void CSMain(uint3 tid : SV_DispatchThreadID) {'#13#10 +
    '  uint s = tid.x * 2654435761u + 1013904223u;'#13#10 +
    '  float x = Randf(s)*2.0f-1.0f;'#13#10 +
    '  float y = Randf(s)*2.0f-1.0f;'#13#10 +
    '  float c = Randf(s);'#13#10 +
    '  uint t = 0;'#13#10 +
    '  float nx, ny;'#13#10 +
    ''#13#10 +
    '  // Build cumulative weight table inline'#13#10 +
    '  float cumW[12];'#13#10 +
    '  float tot = 0.0f;'#13#10 +
    '  for(uint j=0;j<NumXForms;j++){tot+=Weight[j]; cumW[j]=tot;}'#13#10 +
    '  for(uint j=0;j<NumXForms;j++) cumW[j]/=tot;'#13#10 +
    ''#13#10 +
    '  // Warm-up: 20 iterations discarded'#13#10 +
    '  for(uint w=0;w<20u;w++){'#13#10 +
    '    float r = Randf(s); t = 0;'#13#10 +
    '    for(uint j=0;j<NumXForms;j++){if(r<=cumW[j]){t=j;break;}}'#13#10 +
    '    nx = Row1[t].x*x + Row1[t].y*y + Row1[t].z;'#13#10 +
    '    ny = Row2[t].x*x + Row2[t].y*y + Row2[t].z;'#13#10 +
    '    x=nx; y=ny; c=(c+Color[t])*0.5f;'#13#10 +
    '  }'#13#10 +
    ''#13#10 +
    '  // Main iteration loop'#13#10 +
    '  for(uint i=0;i<IterPerThread;i++){'#13#10 +
    '    float r = Randf(s); t = 0;'#13#10 +
    '    for(uint j=0;j<NumXForms;j++){if(r<=cumW[j]){t=j;break;}}'#13#10 +
    '    nx = Row1[t].x*x + Row1[t].y*y + Row1[t].z;'#13#10 +
    '    ny = Row2[t].x*x + Row2[t].y*y + Row2[t].z;'#13#10 +
    '    x=nx; y=ny; c=(c+Color[t])*0.5f;'#13#10 +
    ''#13#10 +
    '    // Map flame coordinates to pixel'#13#10 +
    '    float px = (x*0.5f+0.5f)*float(Width);'#13#10 +
    '    float py = (y*0.5f+0.5f)*float(Height);'#13#10 +
    '    int ix = int(px); int iy = int(py);'#13#10 +
    '    if(ix>=0&&ix<int(Width)&&iy>=0&&iy<int(Height)){'#13#10 +
    '      uint idx = (uint(iy)*Width + uint(ix))*4u;'#13#10 +
    '      uint ci = uint(c*255.5f);'#13#10 +
    '      InterlockedAdd(Histogram[idx+0u], ci);'#13#10 +
    '      InterlockedAdd(Histogram[idx+1u], 255u-ci);'#13#10 +
    '      InterlockedAdd(Histogram[idx+2u], 128u);'#13#10 +
    '      InterlockedAdd(Histogram[idx+3u], 1u);'#13#10 +
    '    }'#13#10 +
    '  }'#13#10 +
    '}'#13#10;

{ ============================================================
  D3D11 COM interface VTable constants
  Derived from d3d11.h method order (IUnknown at 0,1,2 then each D3D11 method)
  ============================================================ }

{ ID3D11Device method indices (after IUnknown 0=QI, 1=AddRef, 2=Release) }
const
  D3D11DEV_CreateBuffer              = 3;
  D3D11DEV_CreateUnorderedAccessView = 8;
  D3D11DEV_CreateComputeShader       = 18;

{ ID3D11DeviceContext method indices }
const
  D3D11CTX_Map                           = 14;
  D3D11CTX_Unmap                         = 15;
  D3D11CTX_CopyResource                  = 47;
  D3D11CTX_CSSetShader                   = 65;
  D3D11CTX_CSSetConstantBuffers          = 68;
  D3D11CTX_CSSetUnorderedAccessViews     = 67;
  D3D11CTX_Dispatch                      = 41;
  D3D11CTX_ClearUnorderedAccessViewUint  = 90;

{ D3D11 constants }
const
  D3D_DRIVER_TYPE_HARDWARE    = 1;
  D3D11_SDK_VERSION           = 7;
  D3D_FEATURE_LEVEL_11_0      = $B000;
  D3D11_BIND_UNORDERED_ACCESS = $80;
  D3D11_BIND_CONSTANT_BUFFER  = $4;
  D3D11_CPU_ACCESS_READ       = $20000;
  D3D11_USAGE_DEFAULT         = 0;
  D3D11_USAGE_STAGING         = 3;
  D3D11_RESOURCE_MISC_BUFFER_ALLOW_RAW_VIEWS = $20;
  D3D11_UAV_DIMENSION_BUFFER  = 1;
  D3D11_BUFFER_UAV_FLAG_RAW   = $1;
  D3D11_MAP_READ              = 1;
  D3D11_MAP_WRITE             = 2;
  DXGI_FORMAT_R32_TYPELESS    = 39;
  DXGI_FORMAT_R32_UINT        = 42;
  D3D11_COMPILE_STANDARD_FILE_INCLUDE = 1;

{ D3DCompile flags }
const
  D3DCOMPILE_OPTIMIZATION_LEVEL0 = $4000;
  D3DCOMPILE_SKIP_OPTIMIZATION   = $4;

{ D3D11 struct sizes }
type
  TD3D11BufferDesc = packed record
    ByteWidth:      Cardinal;
    Usage:          Cardinal;
    BindFlags:      Cardinal;
    CPUAccessFlags: Cardinal;
    MiscFlags:      Cardinal;
    StructureByteStride: Cardinal;
  end;

  TD3D11UAVDesc_Buffer = packed record
    Format:    Cardinal;   { DXGI_FORMAT }
    ViewDim:   Cardinal;   { D3D11_UAV_DIMENSION }
    FirstElement: Cardinal;
    NumElements:  Cardinal;
    Flags:        Cardinal;
    Pad:          Cardinal;
  end;

  TD3D11MappedSubresource = packed record
    pData:      Pointer;
    RowPitch:   Cardinal;
    DepthPitch: Cardinal;
  end;

  { D3D11CreateDevice function pointer type }
  TD3D11CreateDevice = function(
    pAdapter: Pointer;
    DriverType: Cardinal;
    Software: THandle;
    Flags: Cardinal;
    pFeatureLevels: PCardinal;
    FeatureLevels: Cardinal;
    SDKVersion: Cardinal;
    out ppDevice: IUnknown;
    pFeatureLevel: PCardinal;
    out ppImmediateContext: IUnknown
  ): HResult; stdcall;

  { ID3DBlob / ID3D10Blob function pointer shortcuts }
  TGetBufferPointer = function(Self: Pointer): Pointer; stdcall;
  TGetBufferSize    = function(Self: Pointer): NativeUInt; stdcall;

  { D3DCompile function pointer type }
  TD3DCompile = function(
    pSrcData:     Pointer;
    SrcDataSize:  NativeUInt;
    pSourceName:  PAnsiChar;
    pDefines:     Pointer;
    pInclude:     Pointer;
    pEntrypoint:  PAnsiChar;
    pTarget:      PAnsiChar;
    Flags1:       Cardinal;
    Flags2:       Cardinal;
    out ppCode:   IUnknown;
    out ppErrors: IUnknown
  ): HResult; stdcall;

{ Helper: call COM vtable method by index }
type
  PPointerArray = ^TPointerArray;
  TPointerArray = array[0..1023] of Pointer;

function VCall0(Intf: IUnknown; Idx: Integer): HResult;
type TVtbl0 = function(Self: Pointer): HResult; stdcall;
var VTable: PPointerArray;
begin
  VTable := PPointerArray(Pointer(Intf)^);
  Result := TVtbl0(VTable^[Idx])(Pointer(Intf));
end;

{ Helper to get vtable pointer at index }
function VPtr(Intf: IUnknown; Idx: Integer): Pointer;
var VTable: PPointerArray;
begin
  VTable := PPointerArray(Pointer(Intf)^);
  Result := VTable^[Idx];
end;

{ ============================================================
  TD3D11FlameRenderer implementation
  ============================================================ }

constructor TD3D11FlameRenderer.Create;
begin
  inherited Create;
  FInitialized := False;
  FWidth := 0;
  FHeight := 0;
  FDispatchGroups := 256;
  FD3D11Lib := 0;
  FCompilerLib := 0;
end;

destructor TD3D11FlameRenderer.Destroy;
begin
  FShader := nil;
  FHistUAV := nil;
  FHistBuf := nil;
  FStageBuf := nil;
  FConstBuf := nil;
  FContext := nil;
  FDevice := nil;
  if FCompilerLib <> 0 then FreeLibrary(FCompilerLib);
  if FD3D11Lib <> 0 then FreeLibrary(FD3D11Lib);
  inherited;
end;

function TD3D11FlameRenderer.LoadD3DLibraries: Boolean;
begin
  FD3D11Lib := LoadLibrary('d3d11.dll');
  if FD3D11Lib = 0 then
  begin
    Result := False;
    Exit;
  end;
  { Compiler library - try several names }
  FCompilerLib := LoadLibrary('d3dcompiler_47.dll');
  if FCompilerLib = 0 then
    FCompilerLib := LoadLibrary('d3dcompiler_46.dll');
  if FCompilerLib = 0 then
    FCompilerLib := LoadLibrary('d3dcompiler_43.dll');
  Result := (FD3D11Lib <> 0) and (FCompilerLib <> 0);
end;

function TD3D11FlameRenderer.CreateD3D11Device: Boolean;
var
  CreateFn: TD3D11CreateDevice;
  FeatureLevel: Cardinal;
  RequestLevel: Cardinal;
  HR: HResult;
begin
  Result := False;
  CreateFn := GetProcAddress(FD3D11Lib, 'D3D11CreateDevice');
  if not Assigned(CreateFn) then Exit;

  RequestLevel := D3D_FEATURE_LEVEL_11_0;
  HR := CreateFn(
    nil,                      // default adapter
    D3D_DRIVER_TYPE_HARDWARE,
    0,
    0,                        // no debug flags (avoid D3D11SDKLayers dep)
    @RequestLevel,
    1,
    D3D11_SDK_VERSION,
    FDevice,
    @FeatureLevel,
    FContext
  );
  Result := (HR = 0) and Assigned(FDevice) and Assigned(FContext);
end;

function TD3D11FlameRenderer.CompileFlameShader: Boolean;
type
  TCreateCS = function(
    Self: Pointer;
    pShaderBytecode: Pointer;
    BytecodeLength: NativeUInt;
    pClassLinkage: Pointer;
    out ppComputeShader: IUnknown
  ): HResult; stdcall;
var
  CompileFn: TD3DCompile;
  CodeBlob, ErrBlob: IUnknown;
  HR: HResult;
  ByteCode: Pointer;
  ByteCodeSize: NativeUInt;
  CreateCS: TCreateCS;
begin
  Result := False;

  CompileFn := GetProcAddress(FCompilerLib, 'D3DCompile');
  if not Assigned(CompileFn) then Exit;

  ErrBlob := nil;
  CodeBlob := nil;
  HR := CompileFn(
    PAnsiChar(FLAME_SHADER_HLSL),
    Length(FLAME_SHADER_HLSL),
    'FlameShader',
    nil, nil,
    'CSMain',
    'cs_5_0',
    D3DCOMPILE_OPTIMIZATION_LEVEL0,
    0,
    CodeBlob,
    ErrBlob
  );

  if HR <> 0 then
  begin
    { Log compile error if available }
    if Assigned(ErrBlob) then
    begin
      ByteCode := TGetBufferPointer(VPtr(ErrBlob, 3))(Pointer(ErrBlob));
      if Assigned(ByteCode) then
        OutputDebugStringA(PAnsiChar(ByteCode));
    end;
    Exit;
  end;

  ByteCode     := TGetBufferPointer(VPtr(CodeBlob, 3))(Pointer(CodeBlob));
  ByteCodeSize := TGetBufferSize(VPtr(CodeBlob, 4))(Pointer(CodeBlob));

  CreateCS := TCreateCS(VPtr(FDevice, D3D11DEV_CreateComputeShader));
  HR := CreateCS(Pointer(FDevice), ByteCode, ByteCodeSize, nil, FShader);
  Result := (HR = 0) and Assigned(FShader);
end;

function TD3D11FlameRenderer.CreateGPUBuffers(W, H: Integer): Boolean;
type
  TCreateBuf = function(
    Self: Pointer;
    pDesc: Pointer;
    pInitialData: Pointer;
    out ppBuffer: IUnknown
  ): HResult; stdcall;
  TCreateUAV = function(
    Self: Pointer;
    pResource: Pointer;
    pDesc: Pointer;
    out ppUAV: IUnknown
  ): HResult; stdcall;
var
  BufDesc: TD3D11BufferDesc;
  UAVDesc: TD3D11UAVDesc_Buffer;
  CreateBuf: TCreateBuf;
  CreateUAV: TCreateUAV;
  HR: HResult;
  PixelCount: Cardinal;
begin
  Result := False;
  PixelCount := Cardinal(W) * Cardinal(H);
  CreateBuf := TCreateBuf(VPtr(FDevice, D3D11DEV_CreateBuffer));
  CreateUAV := TCreateUAV(VPtr(FDevice, D3D11DEV_CreateUnorderedAccessView));

  { --- Histogram UAV buffer (4 uints per pixel: R G B Count) --- }
  FillChar(BufDesc, SizeOf(BufDesc), 0);
  BufDesc.ByteWidth      := PixelCount * 4 * SizeOf(Cardinal);
  BufDesc.Usage          := D3D11_USAGE_DEFAULT;
  BufDesc.BindFlags      := D3D11_BIND_UNORDERED_ACCESS;
  BufDesc.CPUAccessFlags := 0;
  BufDesc.MiscFlags      := D3D11_RESOURCE_MISC_BUFFER_ALLOW_RAW_VIEWS;
  HR := CreateBuf(Pointer(FDevice), @BufDesc, nil, FHistBuf);
  if HR <> 0 then Exit;

  FillChar(UAVDesc, SizeOf(UAVDesc), 0);
  UAVDesc.Format       := DXGI_FORMAT_R32_TYPELESS;
  UAVDesc.ViewDim      := D3D11_UAV_DIMENSION_BUFFER;
  UAVDesc.FirstElement := 0;
  UAVDesc.NumElements  := PixelCount * 4;
  UAVDesc.Flags        := D3D11_BUFFER_UAV_FLAG_RAW;
  HR := CreateUAV(Pointer(FDevice), Pointer(FHistBuf), @UAVDesc, FHistUAV);
  if HR <> 0 then Exit;

  { --- Staging buffer for CPU readback --- }
  FillChar(BufDesc, SizeOf(BufDesc), 0);
  BufDesc.ByteWidth      := PixelCount * 4 * SizeOf(Cardinal);
  BufDesc.Usage          := D3D11_USAGE_STAGING;
  BufDesc.BindFlags      := 0;
  BufDesc.CPUAccessFlags := D3D11_CPU_ACCESS_READ;
  HR := CreateBuf(Pointer(FDevice), @BufDesc, nil, FStageBuf);
  if HR <> 0 then Exit;

  { --- Constant buffer for flame params --- }
  FillChar(BufDesc, SizeOf(BufDesc), 0);
  BufDesc.ByteWidth      := (SizeOf(TGPUFlameParams) + 15) and not 15; { align 16 }
  BufDesc.Usage          := D3D11_USAGE_DEFAULT;
  BufDesc.BindFlags      := D3D11_BIND_CONSTANT_BUFFER;
  HR := CreateBuf(Pointer(FDevice), @BufDesc, nil, FConstBuf);
  if HR <> 0 then Exit;

  FWidth  := W;
  FHeight := H;
  Result  := True;
end;

function TD3D11FlameRenderer.Initialize: Boolean;
begin
  Result := False;
  if FInitialized then
  begin
    Result := True;
    Exit;
  end;
  try
    if not LoadD3DLibraries then Exit;
    if not CreateD3D11Device then Exit;
    if not CompileFlameShader then Exit;
    FInitialized := True;
    Result := True;
  except
    Result := False;
  end;
end;

function TD3D11FlameRenderer.IsAvailable: Boolean;
begin
  Result := FInitialized;
end;

procedure TD3D11FlameRenderer.LoadFlameParams(const CP: TControlPoint; W, H: Integer);
type
  TUpdateSubresource = procedure(
    Self: Pointer;
    pDstResource: Pointer;
    DstSubresource: Cardinal;
    pDstBox: Pointer;
    pSrcData: Pointer;
    SrcRowPitch: Cardinal;
    SrcDepthPitch: Cardinal
  ); stdcall;
var
  Params: TGPUFlameParams;
  i, N: Integer;
  TotalWeight: Double;
  UpdateFn: TUpdateSubresource;
  NeedRebuf: Boolean;
begin
  NeedRebuf := (FWidth <> W) or (FHeight <> H) or not Assigned(FHistBuf);
  if NeedRebuf then
  begin
    FHistBuf  := nil;
    FHistUAV  := nil;
    FStageBuf := nil;
    FConstBuf := nil;
    if not CreateGPUBuffers(W, H) then Exit;
  end;

  FillChar(Params, SizeOf(Params), 0);
  Params.Width  := W;
  Params.Height := H;
  Params.IterPerThread := 1000;
  N := Min(CP.NumXForms, MAX_GPU_XFORMS);
  Params.NumXForms := N;

  TotalWeight := 0;
  for i := 0 to N - 1 do
    TotalWeight := TotalWeight + CP.xform[i].density;
  if TotalWeight < 1e-10 then TotalWeight := 1;

  for i := 0 to N - 1 do
  begin
    { c[0][0]=a c[0][1]=d  c[1][0]=b c[1][1]=e  c[2][0]=c c[2][1]=f }
    Params.Row1[i].A := CP.xform[i].c[0][0];
    Params.Row1[i].B := CP.xform[i].c[1][0];
    Params.Row1[i].C := CP.xform[i].c[2][0];
    Params.Row2[i].A := CP.xform[i].c[0][1];
    Params.Row2[i].B := CP.xform[i].c[1][1];
    Params.Row2[i].C := CP.xform[i].c[2][1];
    Params.Weight[i] := CP.xform[i].density / TotalWeight;
    Params.Color[i]  := CP.xform[i].color;
  end;

  { UpdateSubresource is at index 48 in ID3D11DeviceContext }
  UpdateFn := TUpdateSubresource(VPtr(FContext, 48));
  UpdateFn(Pointer(FContext), Pointer(FConstBuf), 0, nil, @Params, 0, 0);
end;

procedure TD3D11FlameRenderer.DispatchBatch;
type
  TCSSetShader = procedure(
    Self: Pointer; pCS: Pointer; ppCI: Pointer; NumCI: Cardinal
  ); stdcall;
  TCSSetCB = procedure(
    Self: Pointer; StartSlot: Cardinal; NumBufs: Cardinal; ppCBs: PPointer
  ); stdcall;
  TCSSetUAV = procedure(
    Self: Pointer; StartSlot: Cardinal; NumUAVs: Cardinal;
    ppUAVs: PPointer; pUAVInitCounts: PCardinal
  ); stdcall;
  TDispatch = procedure(
    Self: Pointer; X, Y, Z: Cardinal
  ); stdcall;
var
  ShaderPtr, CBPtr, UAVPtr: Pointer;
  InitCount: Cardinal;
begin
  if not FInitialized or not Assigned(FShader) or
     not Assigned(FConstBuf) or not Assigned(FHistUAV) then Exit;

  ShaderPtr := Pointer(FShader);
  CBPtr     := Pointer(FConstBuf);
  UAVPtr    := Pointer(FHistUAV);
  InitCount := $FFFFFFFF;

  TCSSetShader(VPtr(FContext, D3D11CTX_CSSetShader))(Pointer(FContext), ShaderPtr, nil, 0);
  TCSSetCB(VPtr(FContext, D3D11CTX_CSSetConstantBuffers))(Pointer(FContext), 0, 1, @CBPtr);
  TCSSetUAV(VPtr(FContext, D3D11CTX_CSSetUnorderedAccessViews))(Pointer(FContext), 0, 1, @UAVPtr, @InitCount);
  TDispatch(VPtr(FContext, D3D11CTX_Dispatch))(Pointer(FContext), FDispatchGroups, 1, 1);
end;

procedure TD3D11FlameRenderer.ResetHistogram;
type
  TClearUAV = procedure(
    Self: Pointer; pUAV: Pointer; pValues: PCardinal
  ); stdcall;
var
  Zeros: array[0..3] of Cardinal;
begin
  if not Assigned(FHistUAV) then Exit;
  FillChar(Zeros, SizeOf(Zeros), 0);
  TClearUAV(VPtr(FContext, D3D11CTX_ClearUnorderedAccessViewUint))(
    Pointer(FContext), Pointer(FHistUAV), @Zeros[0]);
end;

function TD3D11FlameRenderer.GetCurrentBitmap(W, H: Integer): TBitmap;
type
  TCopyRes = procedure(Self: Pointer; pDst, pSrc: Pointer); stdcall;
  TMapFn   = function(
    Self: Pointer; pResource: Pointer; Subres: Cardinal;
    MapType: Cardinal; Flags: Cardinal;
    out pMapped: TD3D11MappedSubresource
  ): HResult; stdcall;
  TUnmap   = procedure(Self: Pointer; pResource: Pointer; Subres: Cardinal); stdcall;
var
  Mapped: TD3D11MappedSubresource;
  HR: HResult;
  SrcData: PCardinal;
  Bm: TBitmap;
  x, y: Integer;
  Idx: Cardinal;
  R, G, B, N: Cardinal;
  Scale, LogN: Double;
  MaxN: Cardinal;
  SL: PByteArray;
begin
  Bm := TBitmap.Create;
  Bm.PixelFormat := pf24bit;
  Bm.Width  := W;
  Bm.Height := H;
  Bm.Canvas.Brush.Color := clBlack;
  Bm.Canvas.FillRect(Rect(0, 0, W, H));
  Result := Bm;

  if not FInitialized or not Assigned(FStageBuf) or not Assigned(FHistBuf) then Exit;
  if (FWidth <> W) or (FHeight <> H) then Exit;

  { Copy histogram to staging buffer }
  TCopyRes(VPtr(FContext, D3D11CTX_CopyResource))(
    Pointer(FContext), Pointer(FStageBuf), Pointer(FHistBuf));

  { Map staging buffer for CPU read }
  HR := TMapFn(VPtr(FContext, D3D11CTX_Map))(
    Pointer(FContext), Pointer(FStageBuf), 0, D3D11_MAP_READ, 0, Mapped);
  if HR <> 0 then Exit;

  SrcData := PCardinal(Mapped.pData);
  if not Assigned(SrcData) then
  begin
    TUnmap(VPtr(FContext, D3D11CTX_Unmap))(Pointer(FContext), Pointer(FStageBuf), 0);
    Exit;
  end;

  { Find max count for log-density normalization }
  MaxN := 1;
  for y := 0 to H - 1 do
    for x := 0 to W - 1 do
    begin
      Idx := (Cardinal(y) * Cardinal(W) + Cardinal(x)) * 4;
      N := SrcData[Idx + 3];
      if N > MaxN then MaxN := N;
    end;

  { Apply log-density tone mapping to bitmap }
  if MaxN > 0 then
    Scale := 255.0 / Ln(MaxN + 1)
  else
    Scale := 0;

  for y := 0 to H - 1 do
  begin
    SL := Bm.ScanLine[y];
    for x := 0 to W - 1 do
    begin
      Idx := (Cardinal(y) * Cardinal(W) + Cardinal(x)) * 4;
      N := SrcData[Idx + 3];
      if N > 0 then
      begin
        LogN := Ln(N + 1) * Scale;
        R := SrcData[Idx + 0];
        G := SrcData[Idx + 1];
        B := SrcData[Idx + 2];
        { Normalize channels by count, apply log density }
        SL[x * 3 + 2] := Min(255, Round((R / N) * LogN / 255));
        SL[x * 3 + 1] := Min(255, Round((G / N) * LogN / 255));
        SL[x * 3 + 0] := Min(255, Round((B / N) * LogN / 255));
      end else
      begin
        SL[x * 3 + 0] := 0;
        SL[x * 3 + 1] := 0;
        SL[x * 3 + 2] := 0;
      end;
    end;
  end;

  TUnmap(VPtr(FContext, D3D11CTX_Unmap))(Pointer(FContext), Pointer(FStageBuf), 0);
end;

end.
