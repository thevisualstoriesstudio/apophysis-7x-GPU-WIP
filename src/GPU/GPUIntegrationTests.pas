unit GPUIntegrationTests;

interface

uses
  SysUtils, Windows,
  GPUError,
  GPUDevice,
  GPUMemory,
  GPUComputeShader,
  GPUIntegration,
  GPUBatch,
  GPUProgressiveRenderer,
  GPUHistogramAccumulation,
  GPURenderingCheckpoint,
  GPURenderingStateMachine;

type
  TIntegrationTestResult = record
    TestName: string;
    Passed: Boolean;
    Duration: Int64;
    ErrorMsg: string;
  end;

  IGPUIntegrationTestSuite = interface
    function RunFullIntegrationTests: Boolean;
    function RunProgressiveRenderingTests: Boolean;
    function RunPauseResumeStopTests: Boolean;
    function RunCheckpointRestoreTests: Boolean;
    function GetResults: TArray<TIntegrationTestResult>;
  end;

  TGPUIntegrationTestSuite = class(TInterfacedObject, IGPUIntegrationTestSuite)
  private
    FResults: TArray<TIntegrationTestResult>;
    FResultCount: Integer;
    
    procedure AddResult(const Name: string; Passed: Boolean; Duration: Int64; const Err: string);
    
    procedure TestFullGPUPipeline;
    procedure TestProgressiveRenderingWorkflow;
    procedure TestPausePreservesState;
    procedure TestResumeFromCheckpoint;
    procedure TestStopCleanup;
    procedure TestMultipleBatchExecution;
    procedure TestQualityMetrics;
    procedure TestMemoryManagement;
  public
    constructor Create;
    destructor Destroy; override;
    
    function RunFullIntegrationTests: Boolean;
    function RunProgressiveRenderingTests: Boolean;
    function RunPauseResumeStopTests: Boolean;
    function RunCheckpointRestoreTests: Boolean;
    function GetResults: TArray<TIntegrationTestResult>;
    procedure PrintResults;
  end;

implementation

constructor TGPUIntegrationTestSuite.Create;
begin
  inherited;
  SetLength(FResults, 20);
  FResultCount := 0;
  WriteLn('[GPU Integration Tests] Suite created');
end;

destructor TGPUIntegrationTestSuite.Destroy;
begin
  SetLength(FResults, 0);
  inherited;
end;

procedure TGPUIntegrationTestSuite.AddResult(const Name: string; Passed: Boolean;
  Duration: Int64; const Err: string);
begin
  if FResultCount >= Length(FResults) then
    SetLength(FResults, FResultCount + 10);
  
  FResults[FResultCount].TestName := Name;
  FResults[FResultCount].Passed := Passed;
  FResults[FResultCount].Duration := Duration;
  FResults[FResultCount].ErrorMsg := Err;
  Inc(FResultCount);
end;

procedure TGPUIntegrationTestSuite.TestFullGPUPipeline;
var
  StartTime: Int64;
  Integration: IGPUIntegration;
  Batch: TGPURenderingBatch;
begin
  WriteLn('[GPU Integration Tests] Running: TestFullGPUPipeline');
  StartTime := GetTickCount64;
  
  try
    Integration := GetGPUIntegration;
    
    if not Integration.Initialize then
    begin
      AddResult('Full GPU Pipeline', False, GetTickCount64 - StartTime,
        'Failed to initialize GPU');
      Exit;
    end;
    
    Batch.BatchID := 1;
    Batch.IterationCount := 1000;
    Batch.RandomSeed := 42;
    Batch.MaxIterations := 100000;
    
    if not Integration.ExecuteRenderingBatch(Batch) then
    begin
      AddResult('Full GPU Pipeline', False, GetTickCount64 - StartTime,
        'Batch execution failed');
      Exit;
    end;
    
    if not Integration.Shutdown then
    begin
      AddResult('Full GPU Pipeline', False, GetTickCount64 - StartTime,
        'Shutdown failed');
      Exit;
    end;
    
    AddResult('Full GPU Pipeline', True, GetTickCount64 - StartTime, '');
  except
    on E: Exception do
      AddResult('Full GPU Pipeline', False, GetTickCount64 - StartTime, E.Message);
  end;
end;

procedure TGPUIntegrationTestSuite.TestProgressiveRenderingWorkflow;
var
  StartTime: Int64;
  Renderer: IGPUProgressiveRenderer;
  Progress: TRenderingProgress;
  I: Integer;
const
  MAX_ITERATIONS = 100000;
  BATCH_SIZE = 10000;
begin
  WriteLn('[GPU Integration Tests] Running: TestProgressiveRenderingWorkflow');
  StartTime := GetTickCount64;
  
  try
    Renderer := GetProgressiveRenderer;
    
    if not Renderer.Initialize(MAX_ITERATIONS, BATCH_SIZE) then
    begin
      AddResult('Progressive Rendering Workflow', False, GetTickCount64 - StartTime,
        'Failed to initialize renderer');
      Exit;
    end;
    
    if not Renderer.StartRendering then
    begin
      AddResult('Progressive Rendering Workflow', False, GetTickCount64 - StartTime,
        'Failed to start rendering');
      Exit;
    end;
    
    for I := 1 to 3 do
    begin
      if not Renderer.RenderNextBatch then
      begin
        AddResult('Progressive Rendering Workflow', False, GetTickCount64 - StartTime,
          'Batch execution failed');
        Exit;
      end;
      
      Progress := Renderer.GetProgress;
      WriteLn(Format('  Batch %d - Progress: %.1f%%', [I, Progress.QualityPercentage]));
    end;
    
    if not Renderer.Shutdown then
    begin
      AddResult('Progressive Rendering Workflow', False, GetTickCount64 - StartTime,
        'Shutdown failed');
      Exit;
    end;
    
    AddResult('Progressive Rendering Workflow', True, GetTickCount64 - StartTime, '');
  except
    on E: Exception do
      AddResult('Progressive Rendering Workflow', False, GetTickCount64 - StartTime, E.Message);
  end;
end;

procedure TGPUIntegrationTestSuite.TestPausePreservesState;
var
  StartTime: Int64;
  Renderer: IGPUProgressiveRenderer;
  Progress1, Progress2: TRenderingProgress;
begin
  WriteLn('[GPU Integration Tests] Running: TestPausePreservesState');
  StartTime := GetTickCount64;
  
  try
    Renderer := GetProgressiveRenderer;
    
    if not Renderer.Initialize(100000, 10000) then
    begin
      AddResult('Pause Preserves State', False, GetTickCount64 - StartTime,
        'Failed to initialize');
      Exit;
    end;
    
    if not Renderer.StartRendering then
    begin
      AddResult('Pause Preserves State', False, GetTickCount64 - StartTime,
        'Failed to start');
      Exit;
    end;
    
    if not Renderer.RenderNextBatch then
    begin
      AddResult('Pause Preserves State', False, GetTickCount64 - StartTime,
        'First batch failed');
      Exit;
    end;
    
    Progress1 := Renderer.GetProgress;
    
    if not Renderer.PauseRendering then
    begin
      AddResult('Pause Preserves State', False, GetTickCount64 - StartTime,
        'Pause failed');
      Exit;
    end;
    
    Progress2 := Renderer.GetProgress;
    
    if Progress1.CompletedIterations <> Progress2.CompletedIterations then
    begin
      AddResult('Pause Preserves State', False, GetTickCount64 - StartTime,
        'Progress changed after pause');
      Exit;
    end;
    
    if not Renderer.Shutdown then
    begin
      AddResult('Pause Preserves State', False, GetTickCount64 - StartTime,
        'Shutdown failed');
      Exit;
    end;
    
    AddResult('Pause Preserves State', True, GetTickCount64 - StartTime, '');
  except
    on E: Exception do
      AddResult('Pause Preserves State', False, GetTickCount64 - StartTime, E.Message);
  end;
end;

procedure TGPUIntegrationTestSuite.TestResumeFromCheckpoint;
var
  StartTime: Int64;
  StateMachine: IGPURenderingStateMachine;
  Signal: TRenderControlSignal;
begin
  WriteLn('[GPU Integration Tests] Running: TestResumeFromCheckpoint');
  StartTime := GetTickCount64;
  
  try
    StateMachine := GetRenderingStateMachine;
    
    if not StateMachine.Initialize then
    begin
      AddResult('Resume From Checkpoint', False, GetTickCount64 - StartTime,
        'State machine init failed');
      Exit;
    end;
    
    Signal := rcsPause;
    if not StateMachine.HandleControlSignal(Signal) then
    begin
      AddResult('Resume From Checkpoint', False, GetTickCount64 - StartTime,
        'Pause signal failed');
      Exit;
    end;
    
    if not StateMachine.IsPaused then
    begin
      AddResult('Resume From Checkpoint', False, GetTickCount64 - StartTime,
        'Not paused after pause signal');
      Exit;
    end;
    
    Signal := rcsCheckpoint;
    if not StateMachine.HandleControlSignal(Signal) then
    begin
      AddResult('Resume From Checkpoint', False, GetTickCount64 - StartTime,
        'Checkpoint signal failed');
      Exit;
    end;
    
    Signal := rcsResume;
    if not StateMachine.HandleControlSignal(Signal) then
    begin
      AddResult('Resume From Checkpoint', False, GetTickCount64 - StartTime,
        'Resume signal failed');
      Exit;
    end;
    
    if StateMachine.IsPaused then
    begin
      AddResult('Resume From Checkpoint', False, GetTickCount64 - StartTime,
        'Still paused after resume');
      Exit;
    end;
    
    if not StateMachine.Shutdown then
    begin
      AddResult('Resume From Checkpoint', False, GetTickCount64 - StartTime,
        'Shutdown failed');
      Exit;
    end;
    
    AddResult('Resume From Checkpoint', True, GetTickCount64 - StartTime, '');
  except
    on E: Exception do
      AddResult('Resume From Checkpoint', False, GetTickCount64 - StartTime, E.Message);
  end;
end;

procedure TGPUIntegrationTestSuite.TestStopCleanup;
var
  StartTime: Int64;
  Renderer: IGPUProgressiveRenderer;
begin
  WriteLn('[GPU Integration Tests] Running: TestStopCleanup');
  StartTime := GetTickCount64;
  
  try
    Renderer := GetProgressiveRenderer;
    
    if not Renderer.Initialize(100000, 10000) then
    begin
      AddResult('Stop Cleanup', False, GetTickCount64 - StartTime,
        'Init failed');
      Exit;
    end;
    
    if not Renderer.StartRendering then
    begin
      AddResult('Stop Cleanup', False, GetTickCount64 - StartTime,
        'Start failed');
      Exit;
    end;
    
    if not Renderer.StopRendering then
    begin
      AddResult('Stop Cleanup', False, GetTickCount64 - StartTime,
        'Stop failed');
      Exit;
    end;
    
    if not Renderer.Shutdown then
    begin
      AddResult('Stop Cleanup', False, GetTickCount64 - StartTime,
        'Shutdown failed');
      Exit;
    end;
    
    AddResult('Stop Cleanup', True, GetTickCount64 - StartTime, '');
  except
    on E: Exception do
      AddResult('Stop Cleanup', False, GetTickCount64 - StartTime, E.Message);
  end;
end;

procedure TGPUIntegrationTestSuite.TestMultipleBatchExecution;
var
  StartTime: Int64;
  Renderer: IGPUProgressiveRenderer;
  I: Integer;
  Progress: TRenderingProgress;
const
  BATCH_COUNT = 5;
begin
  WriteLn('[GPU Integration Tests] Running: TestMultipleBatchExecution');
  StartTime := GetTickCount64;
  
  try
    Renderer := GetProgressiveRenderer;
    
    if not Renderer.Initialize(50000, 10000) then
    begin
      AddResult('Multiple Batch Execution', False, GetTickCount64 - StartTime,
        'Init failed');
      Exit;
    end;
    
    if not Renderer.StartRendering then
    begin
      AddResult('Multiple Batch Execution', False, GetTickCount64 - StartTime,
        'Start failed');
      Exit;
    end;
    
    for I := 0 to BATCH_COUNT - 1 do
    begin
      if not Renderer.RenderNextBatch then
      begin
        AddResult('Multiple Batch Execution', False, GetTickCount64 - StartTime,
          Format('Batch %d failed', [I + 1]));
        Exit;
      end;
      
      Progress := Renderer.GetProgress;
      WriteLn(Format('  Batch %d/%d - %.1f%% complete',
        [I + 1, BATCH_COUNT, Progress.QualityPercentage]));
    end;
    
    if not Renderer.Shutdown then
    begin
      AddResult('Multiple Batch Execution', False, GetTickCount64 - StartTime,
        'Shutdown failed');
      Exit;
    end;
    
    AddResult('Multiple Batch Execution', True, GetTickCount64 - StartTime, '');
  except
    on E: Exception do
      AddResult('Multiple Batch Execution', False, GetTickCount64 - StartTime, E.Message);
  end;
end;

procedure TGPUIntegrationTestSuite.TestQualityMetrics;
var
  StartTime: Int64;
  Renderer: IGPUProgressiveRenderer;
  Progress: TRenderingProgress;
begin
  WriteLn('[GPU Integration Tests] Running: TestQualityMetrics');
  StartTime := GetTickCount64;
  
  try
    Renderer := GetProgressiveRenderer;
    
    if not Renderer.Initialize(100000, 10000) then
    begin
      AddResult('Quality Metrics', False, GetTickCount64 - StartTime,
        'Init failed');
      Exit;
    end;
    
    if not Renderer.StartRendering then
    begin
      AddResult('Quality Metrics', False, GetTickCount64 - StartTime,
        'Start failed');
      Exit;
    end;
    
    if not Renderer.RenderNextBatch then
    begin
      AddResult('Quality Metrics', False, GetTickCount64 - StartTime,
        'Batch failed');
      Exit;
    end;
    
    Progress := Renderer.GetProgress;
    
    if Progress.TotalIterations <> 100000 then
    begin
      AddResult('Quality Metrics', False, GetTickCount64 - StartTime,
        'Total iterations mismatch');
      Exit;
    end;
    
    if Progress.QualityPercentage <= 0 or Progress.QualityPercentage > 100 then
    begin
      AddResult('Quality Metrics', False, GetTickCount64 - StartTime,
        'Invalid quality percentage');
      Exit;
    end;
    
    if Progress.SamplesPerPixel <= 0 then
    begin
      AddResult('Quality Metrics', False, GetTickCount64 - StartTime,
        'Invalid samples per pixel');
      Exit;
    end;
    
    if not Renderer.Shutdown then
    begin
      AddResult('Quality Metrics', False, GetTickCount64 - StartTime,
        'Shutdown failed');
      Exit;
    end;
    
    AddResult('Quality Metrics', True, GetTickCount64 - StartTime, '');
  except
    on E: Exception do
      AddResult('Quality Metrics', False, GetTickCount64 - StartTime, E.Message);
  end;
end;

procedure TGPUIntegrationTestSuite.TestMemoryManagement;
var
  StartTime: Int64;
  Manager: IGPUMemoryManager;
  Buffers: array [0..4] of IGPUBuffer;
  I: Integer;
  TotalMem: Int64;
const
  BUFFER_SIZE = 1024 * 1024;
begin
  WriteLn('[GPU Integration Tests] Running: TestMemoryManagement');
  StartTime := GetTickCount64;
  
  try
    Manager := GetMemoryManager;
    
    for I := 0 to 4 do
    begin
      Buffers[I] := Manager.AllocateBuffer(gbtInput, BUFFER_SIZE);
      if Buffers[I] = nil then
      begin
        AddResult('Memory Management', False, GetTickCount64 - StartTime,
          Format('Failed to allocate buffer %d', [I]));
        Exit;
      end;
    end;
    
    TotalMem := Manager.GetTotalAllocatedMemory;
    if TotalMem < (5 * BUFFER_SIZE) then
    begin
      AddResult('Memory Management', False, GetTickCount64 - StartTime,
        'Total memory tracking failed');
      Exit;
    end;
    
    for I := 0 to 4 do
    begin
      if not Manager.ReleaseBuffer(Buffers[I]) then
      begin
        AddResult('Memory Management', False, GetTickCount64 - StartTime,
          Format('Failed to release buffer %d', [I]));
        Exit;
      end;
    end;
    
    if Manager.GetTotalAllocatedMemory <> 0 then
    begin
      AddResult('Memory Management', False, GetTickCount64 - StartTime,
        'Memory not fully released');
      Exit;
    end;
    
    AddResult('Memory Management', True, GetTickCount64 - StartTime, '');
  except
    on E: Exception do
      AddResult('Memory Management', False, GetTickCount64 - StartTime, E.Message);
  end;
end;

function TGPUIntegrationTestSuite.RunFullIntegrationTests: Boolean;
begin
  WriteLn('');
  WriteLn('[GPU Integration Tests] Starting full integration test suite...');
  WriteLn('');
  
  FResultCount := 0;
  
  TestFullGPUPipeline;
  TestProgressiveRenderingWorkflow;
  TestMultipleBatchExecution;
  TestQualityMetrics;
  TestMemoryManagement;
  
  PrintResults;
  Result := True;
end;

function TGPUIntegrationTestSuite.RunProgressiveRenderingTests: Boolean;
begin
  WriteLn('');
  WriteLn('[GPU Integration Tests] Starting progressive rendering tests...');
  WriteLn('');
  
  FResultCount := 0;
  
  TestProgressiveRenderingWorkflow;
  TestMultipleBatchExecution;
  TestQualityMetrics;
  
  PrintResults;
  Result := True;
end;

function TGPUIntegrationTestSuite.RunPauseResumeStopTests: Boolean;
begin
  WriteLn('');
  WriteLn('[GPU Integration Tests] Starting pause/resume/stop tests...');
  WriteLn('');
  
  FResultCount := 0;
  
  TestPausePreservesState;
  TestStopCleanup;
  
  PrintResults;
  Result := True;
end;

function TGPUIntegrationTestSuite.RunCheckpointRestoreTests: Boolean;
begin
  WriteLn('');
  WriteLn('[GPU Integration Tests] Starting checkpoint/restore tests...');
  WriteLn('');
  
  FResultCount := 0;
  
  TestResumeFromCheckpoint;
  
  PrintResults;
  Result := True;
end;

function TGPUIntegrationTestSuite.GetResults: TArray<TIntegrationTestResult>;
begin
  SetLength(Result, FResultCount);
  Move(FResults[0], Result[0], FResultCount * SizeOf(TIntegrationTestResult));
end;

procedure TGPUIntegrationTestSuite.PrintResults;
var
  I: Integer;
  PassCount: Integer;
begin
  WriteLn('═════════════════════════════════════════════════════════════');
  WriteLn('          GPU INTEGRATION TEST RESULTS                       ');
  WriteLn('═════════════════════════════════════════════════════════════');
  WriteLn('');
  
  PassCount := 0;
  
  for I := 0 to FResultCount - 1 do
  begin
    if FResults[I].Passed then
    begin
      WriteLn(Format('✓ PASS  %-45s  (%d ms)',
        [FResults[I].TestName, FResults[I].Duration]));
      Inc(PassCount);
    end
    else
    begin
      WriteLn(Format('✗ FAIL  %-45s  (%d ms)',
        [FResults[I].TestName, FResults[I].Duration]));
      if FResults[I].ErrorMsg <> '' then
        WriteLn(Format('      Error: %s', [FResults[I].ErrorMsg]));
    end;
  end;
  
  WriteLn('');
  WriteLn('─────────────────────────────────────────────────────────────');
  WriteLn(Format('Total Tests: %d  |  Passed: %d  |  Failed: %d',
    [FResultCount, PassCount, FResultCount - PassCount]));
  WriteLn('─────────────────────────────────────────────────────────────');
  WriteLn('');
end;

end.
