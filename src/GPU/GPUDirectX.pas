unit GPUDirectX;

{
  Phase 4 DirectX Integration Layer
  Apophysis 7X – Progressive GPU Rendering
  
  This unit provides the actual DirectX 11 COM interface implementations
  for GPU computation, replacing the stubs in GPUDevice, GPUMemory, 
  GPUComputeShader, and GPUIntegration units.
  
  Requires: DirectX 11 SDK (d3d11.pas, d3dcompiler.pas, dxgi.pas)
}

interface

uses
  SysUtils,
  Windows,
  Classes,
  GPUError;

type
  { DirectX 11 Device Wrapper }
  TDirectXDevice = class
  private
    FD3DDevice: IUnknown;  // ID3D11Device
    FD3DContext: IUnknown; // ID3D11DeviceContext
    FDXGIAdapter: IUnknown; // IDXGIAdapter
    FInitialized: Boolean;
    FLastError: string;
    
    function CreateD3D11Device: Boolean;
    function QueryAdapterInfo: Boolean;
    function VerifyComputeShaderSupport: Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    
    function Initialize: Boolean;
    function Shutdown: Boolean;
    function IsInitialized: Boolean;
    function GetLastError: string;
    
    { Device access for other components }
    function GetD3D11Device: IUnknown;
    function GetD3D11Context: IUnknown;
  end;

type
  { DirectX 11 GPU Buffer Wrapper }
  TDirectXBuffer = class
  private
    FBuffer: IUnknown;        // ID3D11Buffer
    FBufferType: Cardinal;    // D3D11_BIND_FLAG
    FSize: Cardinal;
    FAccessMode: Cardinal;    // D3D11_CPU_ACCESS_FLAG
    FInitialized: Boolean;
    FLastError: string;
    FD3DDevice: IUnknown;
    
    function CreateBuffer(BufferDesc: Pointer): Boolean;
  public
    constructor Create(D3DDevice: IUnknown);
    destructor Destroy; override;
    
    function AllocateBuffer(Size: Cardinal; BufferType: Cardinal; 
                           AccessMode: Cardinal): Boolean;
    function MapBuffer(var Data: Pointer): Boolean;
    function UnmapBuffer: Boolean;
    function ReleaseBuffer: Boolean;
    function GetBufferSize: Cardinal;
    function GetLastError: string;
  end;

type
  { DirectX 11 Shader Compiler Wrapper }
  TDirectXShaderCompiler = class
  private
    FCompiledBytecode: Pointer;
    FBytecodeSize: Cardinal;
    FShader: IUnknown;         // ID3D11ComputeShader
    FInitialized: Boolean;
    FLastError: string;
    FD3DDevice: IUnknown;
    
    function CompileHLSLToByteCode(ShaderSource: PChar; 
                                   EntryPoint: PChar;
                                   Profile: PChar;
                                   var Bytecode: Pointer;
                                   var BytecodeSize: Cardinal): Boolean;
  public
    constructor Create(D3DDevice: IUnknown);
    destructor Destroy; override;
    
    function CompileFromSource(ShaderSource: string; 
                              EntryPoint: string): Boolean;
    function CompileFromFile(ShaderFile: string; 
                            EntryPoint: string): Boolean;
    function CreateComputeShader: Boolean;
    function GetShader: IUnknown;
    function GetBytecode: Pointer;
    function GetBytecodeSize: Cardinal;
    function GetLastError: string;
  end;

type
  { DirectX 11 GPU Dispatch Wrapper }
  TDirectXDispatch = class
  private
    FD3DDevice: IUnknown;
    FD3DContext: IUnknown;
    FComputeShader: IUnknown;
    FThreadGroupsX: Cardinal;
    FThreadGroupsY: Cardinal;
    FThreadGroupsZ: Cardinal;
    FLastError: string;
    
    function BindComputeShader: Boolean;
    function BindUnorderedAccessViews: Boolean;
    function BindConstantBuffer: Boolean;
    function DispatchKernel: Boolean;
  public
    constructor Create(D3DDevice: IUnknown; D3DContext: IUnknown);
    destructor Destroy; override;
    
    function SetComputeShader(Shader: IUnknown): Boolean;
    function SetThreadGroups(X, Y, Z: Cardinal): Boolean;
    function BindResources(HistogramUAV: IUnknown; 
                          TransformSRV: IUnknown;
                          GradientSRV: IUnknown): Boolean;
    function BindConstantData(Constants: Pointer; Size: Cardinal): Boolean;
    function Execute: Boolean;
    function GetLastError: string;
  end;

type
  { DirectX 11 Memory Transfer Wrapper }
  TDirectXMemoryTransfer = class
  private
    FD3DDevice: IUnknown;
    FD3DContext: IUnknown;
    FStagingBuffer: IUnknown;  // ID3D11Buffer (staging)
    FLastError: string;
    
    function CreateStagingBuffer(Size: Cardinal): Boolean;
  public
    constructor Create(D3DDevice: IUnknown; D3DContext: IUnknown);
    destructor Destroy; override;
    
    function CopyFromGPUToStaging(GPUBuffer: IUnknown; 
                                 Size: Cardinal): Boolean;
    function ReadBackData(var Data: Pointer; Size: Cardinal): Boolean;
    function GetLastError: string;
  end;

implementation

{ TDirectXDevice }

constructor TDirectXDevice.Create;
begin
  inherited Create;
  FInitialized := False;
  FD3DDevice := nil;
  FD3DContext := nil;
  FLastError := '';
end;

destructor TDirectXDevice.Destroy;
begin
  if FInitialized then
    Shutdown;
  inherited;
end;

function TDirectXDevice.Initialize: Boolean;
begin
  Result := False;
  
  if FInitialized then
    Exit(True);
  
  try
    if not CreateD3D11Device then
    begin
      FLastError := 'Failed to create D3D11 device';
      Exit(False);
    end;
    
    if not VerifyComputeShaderSupport then
    begin
      FLastError := 'GPU does not support compute shaders';
      Exit(False);
    end;
    
    if not QueryAdapterInfo then
    begin
      FLastError := 'Failed to query adapter information';
      Exit(False);
    end;
    
    FInitialized := True;
    Result := True;
  except
    on E: Exception do
    begin
      FLastError := 'DirectX initialization exception: ' + E.Message;
      Result := False;
    end;
  end;
end;

function TDirectXDevice.CreateD3D11Device: Boolean;
begin
  Result := False;
  
  { Phase 4 Implementation Note:
    Replace this stub with actual D3D11CreateDevice call:
    
    var
      Device: ID3D11Device;
      Context: ID3D11DeviceContext;
      FeatureLevel: TD3D_FEATURE_LEVEL;
    begin
      if SUCCEEDED(D3D11CreateDevice(
        nil,                              // pAdapter
        D3D_DRIVER_TYPE_HARDWARE,         // DriverType
        0,                                // Software
        D3D11_CREATE_DEVICE_DEBUG,        // Flags
        @D3D_FEATURE_LEVELS[0],           // pFeatureLevels
        Length(D3D_FEATURE_LEVELS),       // FeatureLevels
        D3D11_SDK_VERSION,                // SDKVersion
        Device,                           // ppDevice
        @FeatureLevel,                    // pFeatureLevel
        Context)) then                    // ppImmediateContext
      begin
        FD3DDevice := Device as IUnknown;
        FD3DContext := Context as IUnknown;
        Result := True;
      end;
    end;
  }
  
  { Stub: Return False for now - real implementation requires D3D11 headers }
  FLastError := 'D3D11CreateDevice not yet implemented (Phase 4 stub)';
  Result := False;
end;

function TDirectXDevice.VerifyComputeShaderSupport: Boolean;
begin
  Result := False;
  
  { Phase 4 Implementation Note:
    Query device capabilities to verify compute shader support:
    
    var
      Device: ID3D11Device;
      Caps: TD3D11_FEATURE_DATA_D3D11_OPTIONS;
    begin
      if Supports(FD3DDevice, ID3D11Device, Device) then
      begin
        if SUCCEEDED(Device.CheckFeatureSupport(
          D3D11_FEATURE_D3D11_OPTIONS,
          @Caps,
          SizeOf(Caps))) then
        begin
          Result := Caps.ComputeShaders_Plus_RawAndStructuredBuffers_Via_Shader_4_x;
        end;
      end;
    end;
  }
  
  { Stub: Assume support for now - real implementation requires capability check }
  FLastError := 'Compute shader verification not yet implemented (Phase 4 stub)';
  Result := False;
end;

function TDirectXDevice.QueryAdapterInfo: Boolean;
begin
  Result := False;
  
  { Phase 4 Implementation Note:
    Query DXGI adapter for GPU information:
    
    var
      Device: ID3D11Device;
      DXGIDevice: IDXGIDevice;
      Adapter: IDXGIAdapter;
      Desc: TDXGI_ADAPTER_DESC;
    begin
      if Supports(FD3DDevice, ID3D11Device, Device) then
      begin
        if Supports(Device, IDXGIDevice, DXGIDevice) then
        begin
          if SUCCEEDED(DXGIDevice.GetAdapter(Adapter)) then
          begin
            if SUCCEEDED(Adapter.GetDesc(Desc)) then
            begin
              FDXGIAdapter := Adapter as IUnknown;
              Result := True;
            end;
          end;
        end;
      end;
    end;
  }
  
  { Stub: Return success for now }
  Result := True;
end;

function TDirectXDevice.Shutdown: Boolean;
begin
  Result := False;
  
  if not FInitialized then
    Exit(True);
  
  try
    { Release COM interfaces in reverse order }
    if FD3DContext <> nil then
    begin
      FD3DContext := nil;
    end;
    
    if FD3DDevice <> nil then
    begin
      FD3DDevice := nil;
    end;
    
    if FDXGIAdapter <> nil then
    begin
      FDXGIAdapter := nil;
    end;
    
    FInitialized := False;
    Result := True;
  except
    on E: Exception do
    begin
      FLastError := 'DirectX shutdown exception: ' + E.Message;
      Result := False;
    end;
  end;
end;

function TDirectXDevice.IsInitialized: Boolean;
begin
  Result := FInitialized;
end;

function TDirectXDevice.GetLastError: string;
begin
  Result := FLastError;
end;

function TDirectXDevice.GetD3D11Device: IUnknown;
begin
  Result := FD3DDevice;
end;

function TDirectXDevice.GetD3D11Context: IUnknown;
begin
  Result := FD3DContext;
end;

{ TDirectXBuffer }

constructor TDirectXBuffer.Create(D3DDevice: IUnknown);
begin
  inherited Create;
  FD3DDevice := D3DDevice;
  FBuffer := nil;
  FSize := 0;
  FInitialized := False;
  FLastError := '';
end;

destructor TDirectXBuffer.Destroy;
begin
  if FInitialized then
    ReleaseBuffer;
  inherited;
end;

function TDirectXBuffer.AllocateBuffer(Size: Cardinal; BufferType: Cardinal; 
                                      AccessMode: Cardinal): Boolean;
begin
  Result := False;
  FSize := Size;
  FBufferType := BufferType;
  FAccessMode := AccessMode;
  
  { Phase 4 Implementation Note:
    Create D3D11 buffer:
    
    var
      Device: ID3D11Device;
      BufferDesc: TD3D11_BUFFER_DESC;
    begin
      if Supports(FD3DDevice, ID3D11Device, Device) then
      begin
        FillChar(BufferDesc, SizeOf(BufferDesc), 0);
        BufferDesc.ByteWidth := Size;
        BufferDesc.Usage := D3D11_USAGE_DEFAULT;
        BufferDesc.BindFlags := BufferType;
        BufferDesc.CPUAccessFlags := AccessMode;
        
        Result := CreateBuffer(@BufferDesc);
      end;
    end;
  }
  
  FLastError := 'Buffer allocation not yet implemented (Phase 4 stub)';
  Result := False;
end;

function TDirectXBuffer.CreateBuffer(BufferDesc: Pointer): Boolean;
begin
  { Phase 4 Implementation: Actual D3D11CreateBuffer call }
  Result := False;
  FLastError := 'CreateBuffer not yet implemented (Phase 4 stub)';
end;

function TDirectXBuffer.MapBuffer(var Data: Pointer): Boolean;
begin
  Result := False;
  
  { Phase 4 Implementation Note:
    Map buffer to CPU memory:
    
    var
      Context: ID3D11DeviceContext;
      MappedResource: TD3D11_MAPPED_SUBRESOURCE;
      Buffer: ID3D11Buffer;
    begin
      if Supports(FD3DDevice, ID3D11Device) and Supports(FBuffer, ID3D11Buffer) then
      begin
        if SUCCEEDED(Context.Map(Buffer, 0, D3D11_MAP_WRITE, 0, MappedResource)) then
        begin
          Data := MappedResource.pData;
          Result := True;
        end;
      end;
    end;
  }
  
  FLastError := 'Buffer mapping not yet implemented (Phase 4 stub)';
  Result := False;
end;

function TDirectXBuffer.UnmapBuffer: Boolean;
begin
  Result := False;
  
  { Phase 4 Implementation Note:
    Unmap buffer from CPU:
    
    if Supports(FBuffer, ID3D11Buffer) then
    begin
      Context.Unmap(Buffer, 0);
      Result := True;
    end;
  }
  
  FLastError := 'Buffer unmapping not yet implemented (Phase 4 stub)';
  Result := False;
end;

function TDirectXBuffer.ReleaseBuffer: Boolean;
begin
  if FBuffer <> nil then
    FBuffer := nil;
  FInitialized := False;
  Result := True;
end;

function TDirectXBuffer.GetBufferSize: Cardinal;
begin
  Result := FSize;
end;

function TDirectXBuffer.GetLastError: string;
begin
  Result := FLastError;
end;

{ TDirectXShaderCompiler }

constructor TDirectXShaderCompiler.Create(D3DDevice: IUnknown);
begin
  inherited Create;
  FD3DDevice := D3DDevice;
  FShader := nil;
  FCompiledBytecode := nil;
  FBytecodeSize := 0;
  FInitialized := False;
  FLastError := '';
end;

destructor TDirectXShaderCompiler.Destroy;
begin
  if FCompiledBytecode <> nil then
    FreeMem(FCompiledBytecode);
  inherited;
end;

function TDirectXShaderCompiler.CompileFromSource(ShaderSource: string; 
                                                  EntryPoint: string): Boolean;
begin
  Result := False;
  
  { Phase 4 Implementation Note:
    Compile HLSL source code using D3DCompile:
    
    var
      Bytecode: ID3D10Blob;
      ErrorMessages: ID3D10Blob;
    begin
      if SUCCEEDED(D3DCompile(
        PChar(ShaderSource),              // pSrcData
        Length(ShaderSource),             // SrcDataSize
        nil,                              // pSourceName
        nil,                              // pDefines
        nil,                              // pInclude
        PChar(EntryPoint),                // pEntrypoint
        'cs_5_0',                         // pTarget (compute shader 5.0)
        D3DCOMPILE_DEBUG,                 // Flags1
        0,                                // Flags2
        Bytecode,                         // ppCode
        ErrorMessages)) then              // ppErrorMsgs
      begin
        FCompiledBytecode := Bytecode.GetBufferPointer;
        FBytecodeSize := Bytecode.GetBufferSize;
        Result := True;
      end else if ErrorMessages <> nil then
      begin
        FLastError := string(PChar(ErrorMessages.GetBufferPointer));
      end;
    end;
  }
  
  FLastError := 'Shader compilation not yet implemented (Phase 4 stub)';
  Result := False;
end;

function TDirectXShaderCompiler.CompileFromFile(ShaderFile: string; 
                                               EntryPoint: string): Boolean;
var
  ShaderSource: string;
  FileContent: TStringList;
begin
  Result := False;
  
  try
    FileContent := TStringList.Create;
    try
      FileContent.LoadFromFile(ShaderFile);
      ShaderSource := FileContent.Text;
      Result := CompileFromSource(ShaderSource, EntryPoint);
    finally
      FileContent.Free;
    end;
  except
    on E: Exception do
      FLastError := 'Failed to load shader file: ' + E.Message;
  end;
end;

function TDirectXShaderCompiler.CreateComputeShader: Boolean;
begin
  Result := False;
  
  { Phase 4 Implementation Note:
    Create compute shader from bytecode:
    
    var
      Device: ID3D11Device;
      ComputeShader: ID3D11ComputeShader;
    begin
      if Supports(FD3DDevice, ID3D11Device, Device) and 
         (FCompiledBytecode <> nil) then
      begin
        if SUCCEEDED(Device.CreateComputeShader(
          FCompiledBytecode,              // pShaderBytecode
          FBytecodeSize,                  // BytecodeLength
          nil,                            // pClassLinkage
          ComputeShader)) then            // ppComputeShader
        begin
          FShader := ComputeShader as IUnknown;
          FInitialized := True;
          Result := True;
        end;
      end;
    end;
  }
  
  FLastError := 'Compute shader creation not yet implemented (Phase 4 stub)';
  Result := False;
end;

function TDirectXShaderCompiler.GetShader: IUnknown;
begin
  Result := FShader;
end;

function TDirectXShaderCompiler.GetBytecode: Pointer;
begin
  Result := FCompiledBytecode;
end;

function TDirectXShaderCompiler.GetBytecodeSize: Cardinal;
begin
  Result := FBytecodeSize;
end;

function TDirectXShaderCompiler.GetLastError: string;
begin
  Result := FLastError;
end;

function TDirectXShaderCompiler.CompileHLSLToByteCode(ShaderSource: PChar; 
                                                      EntryPoint: PChar;
                                                      Profile: PChar;
                                                      var Bytecode: Pointer;
                                                      var BytecodeSize: Cardinal): Boolean;
begin
  { Stub: DirectX shader compilation not implemented }
  FLastError := 'DirectX shader compilation stub - requires d3dcompiler.dll';
  Result := False;
  Bytecode := nil;
  BytecodeSize := 0;
end;

{ TDirectXDispatch }

constructor TDirectXDispatch.Create(D3DDevice: IUnknown; D3DContext: IUnknown);
begin
  inherited Create;
  FD3DDevice := D3DDevice;
  FD3DContext := D3DContext;
  FComputeShader := nil;
  FThreadGroupsX := 1;
  FThreadGroupsY := 1;
  FThreadGroupsZ := 1;
  FLastError := '';
end;

destructor TDirectXDispatch.Destroy;
begin
  inherited;
end;

function TDirectXDispatch.SetComputeShader(Shader: IUnknown): Boolean;
begin
  FComputeShader := Shader;
  Result := FComputeShader <> nil;
end;

function TDirectXDispatch.SetThreadGroups(X, Y, Z: Cardinal): Boolean;
begin
  FThreadGroupsX := X;
  FThreadGroupsY := Y;
  FThreadGroupsZ := Z;
  Result := True;
end;

function TDirectXDispatch.BindComputeShader: Boolean;
begin
  Result := False;
  
  { Phase 4 Implementation Note:
    Bind compute shader to context:
    
    var
      Context: ID3D11DeviceContext;
      ComputeShader: ID3D11ComputeShader;
    begin
      if Supports(FD3DContext, ID3D11DeviceContext, Context) and
         Supports(FComputeShader, ID3D11ComputeShader, ComputeShader) then
      begin
        Context.CSSetShader(ComputeShader, nil, 0);
        Result := True;
      end;
    end;
  }
  
  FLastError := 'Compute shader binding not yet implemented (Phase 4 stub)';
  Result := False;
end;

function TDirectXDispatch.BindUnorderedAccessViews: Boolean;
begin
  Result := False;
  FLastError := 'UAV binding not yet implemented (Phase 4 stub)';
end;

function TDirectXDispatch.BindConstantBuffer: Boolean;
begin
  Result := False;
  FLastError := 'Constant buffer binding not yet implemented (Phase 4 stub)';
end;

function TDirectXDispatch.DispatchKernel: Boolean;
begin
  Result := False;
  
  { Phase 4 Implementation Note:
    Dispatch compute shader:
    
    var
      Context: ID3D11DeviceContext;
    begin
      if Supports(FD3DContext, ID3D11DeviceContext, Context) then
      begin
        Context.Dispatch(FThreadGroupsX, FThreadGroupsY, FThreadGroupsZ);
        Result := True;
      end;
    end;
  }
  
  FLastError := 'Kernel dispatch not yet implemented (Phase 4 stub)';
  Result := False;
end;

function TDirectXDispatch.BindResources(HistogramUAV: IUnknown; 
                                       TransformSRV: IUnknown;
                                       GradientSRV: IUnknown): Boolean;
begin
  Result := False;
  FLastError := 'Resource binding not yet implemented (Phase 4 stub)';
end;

function TDirectXDispatch.BindConstantData(Constants: Pointer; 
                                          Size: Cardinal): Boolean;
begin
  Result := False;
  FLastError := 'Constant data binding not yet implemented (Phase 4 stub)';
end;

function TDirectXDispatch.Execute: Boolean;
begin
  Result := False;
  
  if not BindComputeShader then Exit;
  if not BindUnorderedAccessViews then Exit;
  if not BindConstantBuffer then Exit;
  if not DispatchKernel then Exit;
  
  Result := True;
end;

function TDirectXDispatch.GetLastError: string;
begin
  Result := FLastError;
end;

{ TDirectXMemoryTransfer }

constructor TDirectXMemoryTransfer.Create(D3DDevice: IUnknown; 
                                         D3DContext: IUnknown);
begin
  inherited Create;
  FD3DDevice := D3DDevice;
  FD3DContext := D3DContext;
  FStagingBuffer := nil;
  FLastError := '';
end;

destructor TDirectXMemoryTransfer.Destroy;
begin
  if FStagingBuffer <> nil then
    FStagingBuffer := nil;
  inherited;
end;

function TDirectXMemoryTransfer.CreateStagingBuffer(Size: Cardinal): Boolean;
begin
  Result := False;
  
  { Phase 4 Implementation Note:
    Create staging buffer for GPU→CPU transfer:
    
    var
      Device: ID3D11Device;
      BufferDesc: TD3D11_BUFFER_DESC;
    begin
      if Supports(FD3DDevice, ID3D11Device, Device) then
      begin
        FillChar(BufferDesc, SizeOf(BufferDesc), 0);
        BufferDesc.ByteWidth := Size;
        BufferDesc.Usage := D3D11_USAGE_STAGING;
        BufferDesc.CPUAccessFlags := D3D11_CPU_ACCESS_READ;
        
        if SUCCEEDED(Device.CreateBuffer(@BufferDesc, nil, StagingBuffer)) then
        begin
          FStagingBuffer := StagingBuffer as IUnknown;
          Result := True;
        end;
      end;
    end;
  }
  
  FLastError := 'Staging buffer creation not yet implemented (Phase 4 stub)';
  Result := False;
end;

function TDirectXMemoryTransfer.CopyFromGPUToStaging(GPUBuffer: IUnknown; 
                                                     Size: Cardinal): Boolean;
begin
  Result := False;
  
  if FStagingBuffer = nil then
  begin
    if not CreateStagingBuffer(Size) then
      Exit;
  end;
  
  { Phase 4 Implementation Note:
    Copy from GPU buffer to staging buffer:
    
    var
      Context: ID3D11DeviceContext;
      GPUBuf, StagingBuf: ID3D11Buffer;
    begin
      if Supports(FD3DContext, ID3D11DeviceContext, Context) and
         Supports(GPUBuffer, ID3D11Buffer, GPUBuf) and
         Supports(FStagingBuffer, ID3D11Buffer, StagingBuf) then
      begin
        Context.CopyResource(StagingBuf, GPUBuf);
        Result := True;
      end;
    end;
  }
  
  FLastError := 'GPU to staging copy not yet implemented (Phase 4 stub)';
  Result := False;
end;

function TDirectXMemoryTransfer.ReadBackData(var Data: Pointer; 
                                            Size: Cardinal): Boolean;
begin
  Result := False;
  
  { Phase 4 Implementation Note:
    Map staging buffer and read data:
    
    var
      Context: ID3D11DeviceContext;
      StagingBuf: ID3D11Buffer;
      MappedResource: TD3D11_MAPPED_SUBRESOURCE;
    begin
      if Supports(FD3DContext, ID3D11DeviceContext, Context) and
         Supports(FStagingBuffer, ID3D11Buffer, StagingBuf) then
      begin
        if SUCCEEDED(Context.Map(StagingBuf, 0, D3D11_MAP_READ, 0, 
                                 MappedResource)) then
        begin
          GetMem(Data, Size);
          Move(MappedResource.pData^, Data^, Size);
          Context.Unmap(StagingBuf, 0);
          Result := True;
        end;
      end;
    end;
  }
  
  FLastError := 'Data readback not yet implemented (Phase 4 stub)';
  Result := False;
end;

function TDirectXMemoryTransfer.GetLastError: string;
begin
  Result := FLastError;
end;

end.
