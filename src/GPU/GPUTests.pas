unit GPUTests;

interface

uses
  SysUtils, Windows,
  GPUError,
  GPUDevice,
  GPUMemory,
  GPUComputeShader,
  GPUIntegration;

type
  TTestResult = record
    TestName: string;
    Passed: Boolean;
    ErrorMessage: string;
    ExecutionTimeMs: Int64;
  end;

  IGPUTestSuite = interface
    function RunAllTests: Boolean;
    function GetTestResults: TArray<TTestResult>;
    function GetPassCount: Integer;
    function GetFailCount: Integer;
  end;

  TGPUTestSuite = class(TInterfacedObject, IGPUTestSuite)
  private
    FResults: TArray<TTestResult>;
    FResultCount: Integer;
    
    procedure AddResult(const TestName: string; Passed: Boolean;
      const ErrorMessage: string; ExecutionTimeMs: Int64);
    
    procedure TestGPUDeviceInitialization;
    procedure TestGPUMemoryAllocation;
    procedure TestGPUShaderCompilation;
    procedure TestGPUIntegrationInitialization;
    procedure TestGPUMemoryTracking;
    procedure TestGPUControlSignals;
    procedure TestGPUResourceCleanup;
  public
    constructor Create;
    destructor Destroy; override;
    
    function RunAllTests: Boolean;
    function GetTestResults: TArray<TTestResult>;
    function GetPassCount: Integer;
    function GetFailCount: Integer;
    procedure PrintResults;
  end;

function GetTestSuite: IGPUTestSuite;

implementation

var
  GTestSuiteInstance: IGPUTestSuite;

function GetTestSuite: IGPUTestSuite;
begin
  if GTestSuiteInstance = nil then
    GTestSuiteInstance := TGPUTestSuite.Create;
  Result := GTestSuiteInstance;
end;

constructor TGPUTestSuite.Create;
begin
  inherited Create;
  SetLength(FResults, 10);
  FResultCount := 0;
  WriteLn('[GPU Test] Test suite created');
end;

destructor TGPUTestSuite.Destroy;
begin
  SetLength(FResults, 0);
  inherited;
end;

procedure TGPUTestSuite.AddResult(const TestName: string; Passed: Boolean;
  const ErrorMessage: string; ExecutionTimeMs: Int64);
begin
  if FResultCount >= Length(FResults) then
    SetLength(FResults, FResultCount + 10);
  
  FResults[FResultCount].TestName := TestName;
  FResults[FResultCount].Passed := Passed;
  FResults[FResultCount].ErrorMessage := ErrorMessage;
  FResults[FResultCount].ExecutionTimeMs := ExecutionTimeMs;
  
  Inc(FResultCount);
end;

procedure TGPUTestSuite.TestGPUDeviceInitialization;
var
  StartTime: Int64;
  Device: IGPUDevice;
  Caps: TGPUDeviceCapabilities;
begin
  WriteLn('[GPU Test] Running: TestGPUDeviceInitialization');
  
  StartTime := GetTickCount64;
  
  try
    Device := GetGPUDevice;
    
    if not Device.Initialize then
    begin
      AddResult('GPU Device Initialization', False, 'Failed to initialize device', GetTickCount64 - StartTime);
      Exit;
    end;
    
    if not Device.IsAvailable then
    begin
      AddResult('GPU Device Initialization', False, 'Device not available after init', GetTickCount64 - StartTime);
      Exit;
    end;
    
    Caps := Device.GetCapabilities;
    
    if not Caps.HasComputeShader then
    begin
      AddResult('GPU Device Initialization', False, 'Compute shaders not supported', GetTickCount64 - StartTime);
      Exit;
    end;
    
    if Device.Shutdown then
      AddResult('GPU Device Initialization', True, '', GetTickCount64 - StartTime)
    else
      AddResult('GPU Device Initialization', False, 'Failed to shutdown device', GetTickCount64 - StartTime);
  except
    on E: Exception do
      AddResult('GPU Device Initialization', False, E.Message, GetTickCount64 - StartTime);
  end;
end;

procedure TGPUTestSuite.TestGPUMemoryAllocation;
var
  StartTime: Int64;
  Manager: IGPUMemoryManager;
  Buffer: IGPUBuffer;
const
  TEST_SIZE = 1024 * 1024;
begin
  WriteLn('[GPU Test] Running: TestGPUMemoryAllocation');
  
  StartTime := GetTickCount64;
  
  try
    Manager := GetMemoryManager;
    
    Buffer := Manager.AllocateBuffer(gbtHistogram, TEST_SIZE);
    
    if Buffer = nil then
    begin
      AddResult('GPU Memory Allocation', False, 'Failed to allocate buffer', GetTickCount64 - StartTime);
      Exit;
    end;
    
    if Buffer.GetSize <> TEST_SIZE then
    begin
      AddResult('GPU Memory Allocation', False, 'Buffer size mismatch', GetTickCount64 - StartTime);
      Exit;
    end;
    
    if Buffer.GetState <> gbsAllocated then
    begin
      AddResult('GPU Memory Allocation', False, 'Buffer not in allocated state', GetTickCount64 - StartTime);
      Exit;
    end;
    
    if Manager.ReleaseBuffer(Buffer) then
      AddResult('GPU Memory Allocation', True, '', GetTickCount64 - StartTime)
    else
      AddResult('GPU Memory Allocation', False, 'Failed to release buffer', GetTickCount64 - StartTime);
  except
    on E: Exception do
      AddResult('GPU Memory Allocation', False, E.Message, GetTickCount64 - StartTime);
  end;
end;

procedure TGPUTestSuite.TestGPUShaderCompilation;
var
  StartTime: Int64;
  Compiler: IGPUShaderCompiler;
  Shader: IGPUShader;
begin
  WriteLn('[GPU Test] Running: TestGPUShaderCompilation');
  
  StartTime := GetTickCount64;
  
  try
    Compiler := GetShaderCompiler;
    
    Shader := Compiler.CompileShader(stFractalRender, '', [scfOptimize]);
    
    if Shader = nil then
    begin
      AddResult('GPU Shader Compilation', False, 'Failed to compile shader', GetTickCount64 - StartTime);
      Exit;
    end;
    
    if not Shader.IsCompiled then
    begin
      AddResult('GPU Shader Compilation', False, 'Shader not compiled', GetTickCount64 - StartTime);
      Exit;
    end;
    
    if Shader.GetBytecodeSize = 0 then
    begin
      AddResult('GPU Shader Compilation', False, 'Bytecode size is zero', GetTickCount64 - StartTime);
      Exit;
    end;
    
    if Compiler.ReleaseShader(Shader) then
      AddResult('GPU Shader Compilation', True, '', GetTickCount64 - StartTime)
    else
      AddResult('GPU Shader Compilation', False, 'Failed to release shader', GetTickCount64 - StartTime);
  except
    on E: Exception do
      AddResult('GPU Shader Compilation', False, E.Message, GetTickCount64 - StartTime);
  end;
end;

procedure TGPUTestSuite.TestGPUIntegrationInitialization;
var
  StartTime: Int64;
  Integration: IGPUIntegration;
begin
  WriteLn('[GPU Test] Running: TestGPUIntegrationInitialization');
  
  StartTime := GetTickCount64;
  
  try
    Integration := GetGPUIntegration;
    
    if not Integration.Initialize then
    begin
      AddResult('GPU Integration Initialization', False, 'Failed to initialize integration', GetTickCount64 - StartTime);
      Exit;
    end;
    
    if not Integration.IsGPUAvailable then
    begin
      AddResult('GPU Integration Initialization', False, 'GPU not available after init', GetTickCount64 - StartTime);
      Exit;
    end;
    
    if Integration.GetHistogramBuffer = nil then
    begin
      AddResult('GPU Integration Initialization', False, 'Histogram buffer not allocated', GetTickCount64 - StartTime);
      Exit;
    end;
    
    if Integration.Shutdown then
      AddResult('GPU Integration Initialization', True, '', GetTickCount64 - StartTime)
    else
      AddResult('GPU Integration Initialization', False, 'Failed to shutdown integration', GetTickCount64 - StartTime);
  except
    on E: Exception do
      AddResult('GPU Integration Initialization', False, E.Message, GetTickCount64 - StartTime);
  end;
end;

procedure TGPUTestSuite.TestGPUMemoryTracking;
var
  StartTime: Int64;
  Manager: IGPUMemoryManager;
  Buffer1, Buffer2: IGPUBuffer;
  TotalMem: Int64;
const
  SIZE1 = 1024 * 100;
  SIZE2 = 1024 * 200;
begin
  WriteLn('[GPU Test] Running: TestGPUMemoryTracking');
  
  StartTime := GetTickCount64;
  
  try
    Manager := GetMemoryManager;
    
    Buffer1 := Manager.AllocateBuffer(gbtInput, SIZE1);
    Buffer2 := Manager.AllocateBuffer(gbtConstant, SIZE2);
    
    if Buffer1 = nil then
    begin
      AddResult('GPU Memory Tracking', False, 'Failed to allocate buffer 1', GetTickCount64 - StartTime);
      Exit;
    end;
    
    if Buffer2 = nil then
    begin
      AddResult('GPU Memory Tracking', False, 'Failed to allocate buffer 2', GetTickCount64 - StartTime);
      Exit;
    end;
    
    TotalMem := Manager.GetTotalAllocatedMemory;
    
    if TotalMem < (SIZE1 + SIZE2) then
    begin
      AddResult('GPU Memory Tracking', False, 'Total memory not tracked correctly', GetTickCount64 - StartTime);
      Exit;
    end;
    
    Manager.ReleaseBuffer(Buffer1);
    Manager.ReleaseBuffer(Buffer2);
    
    if Manager.GetTotalAllocatedMemory = 0 then
      AddResult('GPU Memory Tracking', True, '', GetTickCount64 - StartTime)
    else
      AddResult('GPU Memory Tracking', False, 'Memory not released properly', GetTickCount64 - StartTime);
  except
    on E: Exception do
      AddResult('GPU Memory Tracking', False, E.Message, GetTickCount64 - StartTime);
  end;
end;

procedure TGPUTestSuite.TestGPUControlSignals;
var
  StartTime: Int64;
  Integration: IGPUIntegration;
  Batch: TGPURenderingBatch;
begin
  WriteLn('[GPU Test] Running: TestGPUControlSignals');
  
  StartTime := GetTickCount64;
  
  try
    Integration := GetGPUIntegration;
    
    if not Integration.Initialize then
    begin
      AddResult('GPU Control Signals', False, 'Failed to initialize', GetTickCount64 - StartTime);
      Exit;
    end;
    
    Batch.BatchID := 1;
    Batch.IterationCount := 1000;
    Batch.RandomSeed := 12345;
    Batch.MaxIterations := 100000;
    
    if not Integration.ExecuteRenderingBatch(Batch) then
    begin
      AddResult('GPU Control Signals', False, 'Failed to execute batch', GetTickCount64 - StartTime);
      Exit;
    end;
    
    if not Integration.PauseRendering then
    begin
      AddResult('GPU Control Signals', False, 'Failed to pause rendering', GetTickCount64 - StartTime);
      Exit;
    end;
    
    if not Integration.ResumeRendering then
    begin
      AddResult('GPU Control Signals', False, 'Failed to resume rendering', GetTickCount64 - StartTime);
      Exit;
    end;
    
    if not Integration.StopRendering then
    begin
      AddResult('GPU Control Signals', False, 'Failed to stop rendering', GetTickCount64 - StartTime);
      Exit;
    end;
    
    if Integration.Shutdown then
      AddResult('GPU Control Signals', True, '', GetTickCount64 - StartTime)
    else
      AddResult('GPU Control Signals', False, 'Failed to shutdown', GetTickCount64 - StartTime);
  except
    on E: Exception do
      AddResult('GPU Control Signals', False, E.Message, GetTickCount64 - StartTime);
  end;
end;

procedure TGPUTestSuite.TestGPUResourceCleanup;
var
  StartTime: Int64;
  Manager: IGPUMemoryManager;
  Compiler: IGPUShaderCompiler;
  Device: IGPUDevice;
begin
  WriteLn('[GPU Test] Running: TestGPUResourceCleanup');
  
  StartTime := GetTickCount64;
  
  try
    Manager := GetMemoryManager;
    Compiler := GetShaderCompiler;
    Device := GetGPUDevice;
    
    if not Manager.ReleaseAllBuffers then
    begin
      AddResult('GPU Resource Cleanup', False, 'Failed to release all buffers', GetTickCount64 - StartTime);
      Exit;
    end;
    
    if Manager.GetTotalAllocatedMemory <> 0 then
    begin
      AddResult('GPU Resource Cleanup', False, 'Memory not fully released', GetTickCount64 - StartTime);
      Exit;
    end;
    
    if Device.Shutdown then
      AddResult('GPU Resource Cleanup', True, '', GetTickCount64 - StartTime)
    else
      AddResult('GPU Resource Cleanup', False, 'Failed to shutdown device', GetTickCount64 - StartTime);
  except
    on E: Exception do
      AddResult('GPU Resource Cleanup', False, E.Message, GetTickCount64 - StartTime);
  end;
end;

function TGPUTestSuite.RunAllTests: Boolean;
begin
  WriteLn('[GPU Test] Starting GPU test suite...');
  WriteLn('');
  
  FResultCount := 0;
  
  TestGPUDeviceInitialization;
  TestGPUMemoryAllocation;
  TestGPUShaderCompilation;
  TestGPUIntegrationInitialization;
  TestGPUMemoryTracking;
  TestGPUControlSignals;
  TestGPUResourceCleanup;
  
  PrintResults;
  
  Result := GetFailCount = 0;
end;

function TGPUTestSuite.GetTestResults: TArray<TTestResult>;
begin
  SetLength(Result, FResultCount);
  Move(FResults[0], Result[0], FResultCount * SizeOf(TTestResult));
end;

function TGPUTestSuite.GetPassCount: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to FResultCount - 1 do
    if FResults[I].Passed then
      Inc(Result);
end;

function TGPUTestSuite.GetFailCount: Integer;
begin
  Result := FResultCount - GetPassCount;
end;

procedure TGPUTestSuite.PrintResults;
var
  I: Integer;
  Status: string;
begin
  WriteLn('');
  WriteLn('═══════════════════════════════════════════════════════════');
  WriteLn('                   GPU TEST RESULTS                         ');
  WriteLn('═══════════════════════════════════════════════════════════');
  WriteLn('');
  
  for I := 0 to FResultCount - 1 do
  begin
    if FResults[I].Passed then
      Status := '✓ PASS'
    else
      Status := '✗ FAIL';
    
    WriteLn(Format('%s  %-40s  (%d ms)',
      [Status, FResults[I].TestName, FResults[I].ExecutionTimeMs]));
    
    if not FResults[I].Passed and (FResults[I].ErrorMessage <> '') then
      WriteLn(Format('      Error: %s', [FResults[I].ErrorMessage]));
  end;
  
  WriteLn('');
  WriteLn('───────────────────────────────────────────────────────────');
  WriteLn(Format('Total Tests: %d  |  Passed: %d  |  Failed: %d',
    [FResultCount, GetPassCount, GetFailCount]));
  WriteLn('───────────────────────────────────────────────────────────');
  WriteLn('');
end;

end.
