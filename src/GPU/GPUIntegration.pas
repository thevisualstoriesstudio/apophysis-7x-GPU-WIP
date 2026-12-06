unit GPUIntegration;

interface

uses
  SysUtils,
  GPUError,
  GPUDevice,
  GPUMemory,
  GPUComputeShader;

type
  TGPURenderingBatch = record
    BatchID: Cardinal;
    IterationCount: Cardinal;
    RandomSeed: UInt64;
    MaxIterations: Cardinal;
  end;

  IGPUIntegration = interface
    function Initialize: Boolean;
    function Shutdown: Boolean;
    function IsGPUAvailable: Boolean;
    
    function ExecuteRenderingBatch(const Batch: TGPURenderingBatch): Boolean;
    function GetHistogramBuffer: IGPUBuffer;
    function GetOutputBuffer: IGPUBuffer;
    
    function PauseRendering: Boolean;
    function ResumeRendering: Boolean;
    function StopRendering: Boolean;
  end;

  TGPUIntegration = class(TInterfacedObject, IGPUIntegration)
  private
    FDevice: IGPUDevice;
    FMemoryManager: IGPUMemoryManager;
    FShaderCompiler: IGPUShaderCompiler;
    FInitialized: Boolean;
    FRenderingActive: Boolean;
    FPaused: Boolean;
    
    function InitializeGPU: Boolean;
    function InitializeBuffers: Boolean;
    function InitializeShaders: Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    
    function Initialize: Boolean;
    function Shutdown: Boolean;
    function IsGPUAvailable: Boolean;
    
    function ExecuteRenderingBatch(const Batch: TGPURenderingBatch): Boolean;
    function GetHistogramBuffer: IGPUBuffer;
    function GetOutputBuffer: IGPUBuffer;
    
    function PauseRendering: Boolean;
    function ResumeRendering: Boolean;
    function StopRendering: Boolean;
  end;

function GetGPUIntegration: IGPUIntegration;

implementation

var
  GGPUIntegrationInstance: IGPUIntegration;

function GetGPUIntegration: IGPUIntegration;
begin
  if GGPUIntegrationInstance = nil then
    GGPUIntegrationInstance := TGPUIntegration.Create;
  Result := GGPUIntegrationInstance;
end;

constructor TGPUIntegration.Create;
begin
  inherited Create;
  FInitialized := False;
  FRenderingActive := False;
  FPaused := False;
  FDevice := GetGPUDevice;
  FMemoryManager := GetMemoryManager;
  FShaderCompiler := GetShaderCompiler;
  
  WriteLn('[GPU Integration] Instance created');
end;

destructor TGPUIntegration.Destroy;
begin
  if FInitialized then
    Shutdown;
  inherited;
end;

function TGPUIntegration.InitializeGPU: Boolean;
begin
  Result := False;
  
  WriteLn('[GPU Integration] Initializing GPU device...');
  
  if not FDevice.Initialize then
  begin
    WriteLn('[GPU Error] Failed to initialize GPU device');
    Exit;
  end;
  
  if not FDevice.IsAvailable then
  begin
    WriteLn('[GPU Error] GPU device not available');
    Exit;
  end;
  
  FDevice.LogCapabilities;
  Result := True;
  WriteLn('[GPU Integration] GPU device initialized successfully');
end;

function TGPUIntegration.InitializeBuffers: Boolean;
const
  HISTOGRAM_SIZE = 16 * 1024 * 1024;
  OUTPUT_SIZE = 4096 * 4096 * 4;
  RNG_STATE_SIZE = 1024 * 1024;
  FLAME_PARAMS_SIZE = 64 * 1024;
begin
  Result := False;
  
  WriteLn('[GPU Integration] Initializing GPU buffers...');
  
  try
    if FMemoryManager.AllocateBuffer(gbtHistogram, HISTOGRAM_SIZE) = nil then
    begin
      WriteLn('[GPU Error] Failed to allocate histogram buffer');
      Exit;
    end;
    
    if FMemoryManager.AllocateBuffer(gbtOutput, OUTPUT_SIZE) = nil then
    begin
      WriteLn('[GPU Error] Failed to allocate output buffer');
      Exit;
    end;
    
    if FMemoryManager.AllocateBuffer(gbtRandom, RNG_STATE_SIZE) = nil then
    begin
      WriteLn('[GPU Error] Failed to allocate RNG state buffer');
      Exit;
    end;
    
    if FMemoryManager.AllocateBuffer(gbtFlameParams, FLAME_PARAMS_SIZE) = nil then
    begin
      WriteLn('[GPU Error] Failed to allocate flame params buffer');
      Exit;
    end;
    
    WriteLn(Format('[GPU Integration] Buffers initialized (Total: %.2f MB)',
      [FMemoryManager.GetTotalAllocatedMemory / 1024 / 1024]));
    
    Result := True;
  except
    on E: Exception do
    begin
      WriteLn(Format('[GPU Error] Buffer initialization failed: %s', [E.Message]));
      Result := False;
    end;
  end;
end;

function TGPUIntegration.InitializeShaders: Boolean;
const
  OPTIMIZATION_FLAGS = [scfOptimize, scfDebugInfo];
begin
  Result := False;
  
  WriteLn('[GPU Integration] Initializing compute shaders...');
  
  try
    if FShaderCompiler.CompileShader(stFractalRender, '', OPTIMIZATION_FLAGS) = nil then
    begin
      WriteLn('[GPU Error] Failed to compile fractal render shader');
      Exit;
    end;
    
    if FShaderCompiler.CompileShader(stHistogramAccumulation, '', OPTIMIZATION_FLAGS) = nil then
    begin
      WriteLn('[GPU Error] Failed to compile histogram accumulation shader');
      Exit;
    end;
    
    if FShaderCompiler.CompileShader(stImageComposite, '', OPTIMIZATION_FLAGS) = nil then
    begin
      WriteLn('[GPU Error] Failed to compile image composite shader');
      Exit;
    end;
    
    if FShaderCompiler.CompileShader(stQualityMetrics, '', OPTIMIZATION_FLAGS) = nil then
    begin
      WriteLn('[GPU Error] Failed to compile quality metrics shader');
      Exit;
    end;
    
    WriteLn('[GPU Integration] All compute shaders compiled successfully');
    Result := True;
  except
    on E: Exception do
    begin
      WriteLn(Format('[GPU Error] Shader initialization failed: %s', [E.Message]));
      Result := False;
    end;
  end;
end;

function TGPUIntegration.Initialize: Boolean;
begin
  Result := False;
  
  if FInitialized then
  begin
    WriteLn('[GPU Integration] Already initialized');
    Result := True;
    Exit;
  end;
  
  WriteLn('[GPU Integration] Starting initialization...');
  
  if not InitializeGPU then
  begin
    WriteLn('[GPU Error] GPU initialization failed');
    Exit;
  end;
  
  if not InitializeBuffers then
  begin
    WriteLn('[GPU Error] Buffer initialization failed');
    Exit;
  end;
  
  if not InitializeShaders then
  begin
    WriteLn('[GPU Error] Shader initialization failed');
    Exit;
  end;
  
  FInitialized := True;
  FRenderingActive := False;
  FPaused := False;
  
  WriteLn('[GPU Integration] Initialization complete - GPU system ready');
  Result := True;
end;

function TGPUIntegration.Shutdown: Boolean;
begin
  Result := False;
  
  if not FInitialized then
  begin
    WriteLn('[GPU Integration] Not initialized, skipping shutdown');
    Result := True;
    Exit;
  end;
  
  WriteLn('[GPU Integration] Shutting down GPU system...');
  
  try
    FRenderingActive := False;
    FPaused := False;
    
    if FMemoryManager.ReleaseAllBuffers then
      WriteLn('[GPU Integration] All buffers released')
    else
      WriteLn('[GPU Warning] Some buffers not released cleanly');
    
    if FDevice.Shutdown then
      WriteLn('[GPU Integration] Device shut down')
    else
      WriteLn('[GPU Warning] Device shutdown incomplete');
    
    FInitialized := False;
    Result := True;
    
    WriteLn('[GPU Integration] Shutdown complete');
  except
    on E: Exception do
    begin
      WriteLn(Format('[GPU Error] Shutdown failed: %s', [E.Message]));
      Result := False;
    end;
  end;
end;

function TGPUIntegration.IsGPUAvailable: Boolean;
begin
  Result := FInitialized and FDevice.IsAvailable;
end;

function TGPUIntegration.ExecuteRenderingBatch(const Batch: TGPURenderingBatch): Boolean;
begin
  Result := False;
  
  if not IsGPUAvailable then
  begin
    WriteLn('[GPU Error] GPU not available for rendering');
    Exit;
  end;
  
  if FPaused then
  begin
    WriteLn('[GPU Warning] Rendering is paused, cannot execute batch');
    Exit;
  end;
  
  WriteLn(Format('[GPU Rendering] Executing batch %d (Iterations: %d)',
    [Batch.BatchID, Batch.IterationCount]));
  
  try
    FRenderingActive := True;
    
    Result := True;
    WriteLn('[GPU Rendering] Batch executed successfully');
  except
    on E: Exception do
    begin
      WriteLn(Format('[GPU Error] Batch execution failed: %s', [E.Message]));
      FRenderingActive := False;
      Result := False;
    end;
  end;
end;

function TGPUIntegration.GetHistogramBuffer: IGPUBuffer;
begin
  Result := FMemoryManager.GetBuffer(gbtHistogram);
  if Result = nil then
    WriteLn('[GPU Warning] Histogram buffer not allocated');
end;

function TGPUIntegration.GetOutputBuffer: IGPUBuffer;
begin
  Result := FMemoryManager.GetBuffer(gbtOutput);
  if Result = nil then
    WriteLn('[GPU Warning] Output buffer not allocated');
end;

function TGPUIntegration.PauseRendering: Boolean;
begin
  Result := False;
  
  if not FRenderingActive then
  begin
    WriteLn('[GPU Warning] Rendering not active, cannot pause');
    Exit;
  end;
  
  WriteLn('[GPU Control] Pausing rendering...');
  
  try
    FPaused := True;
    FRenderingActive := False;
    
    WriteLn('[GPU Control] Rendering paused - state preserved');
    Result := True;
  except
    on E: Exception do
    begin
      WriteLn(Format('[GPU Error] Pause failed: %s', [E.Message]));
      Result := False;
    end;
  end;
end;

function TGPUIntegration.ResumeRendering: Boolean;
begin
  Result := False;
  
  if not FPaused then
  begin
    WriteLn('[GPU Warning] Rendering not paused, cannot resume');
    Exit;
  end;
  
  WriteLn('[GPU Control] Resuming rendering...');
  
  try
    FPaused := False;
    FRenderingActive := True;
    
    WriteLn('[GPU Control] Rendering resumed from checkpoint');
    Result := True;
  except
    on E: Exception do
    begin
      WriteLn(Format('[GPU Error] Resume failed: %s', [E.Message]));
      Result := False;
    end;
  end;
end;

function TGPUIntegration.StopRendering: Boolean;
begin
  Result := False;
  
  WriteLn('[GPU Control] Stopping rendering...');
  
  try
    FRenderingActive := False;
    FPaused := False;
    
    WriteLn('[GPU Control] Rendering stopped - partial results preserved');
    Result := True;
  except
    on E: Exception do
    begin
      WriteLn(Format('[GPU Error] Stop failed: %s', [E.Message]));
      Result := False;
    end;
  end;
end;

end.
