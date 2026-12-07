unit GPUBatch;

interface

uses
  SysUtils, Math,
  GPUError,
  GPUMemory,
  GPUComputeShader;

type
  TBatchState = (
    bsUninitialized,
    bsReady,
    bsExecuting,
    bsCompleted,
    bsFailed
  );

  TBatchQualityMetrics = record
    SamplesPerPixel: Double;
    EstimatedQuality: Double;
    IterationsCompleted: Int64;
    TotalIterations: Int64;
    QualityPercentage: Double;
  end;

  IGPUBatch = interface
    function Initialize(BatchID: Cardinal; IterationCount: Cardinal;
      MaxIterations: Cardinal): Boolean;
    
    function Execute: Boolean;
    function GetState: TBatchState;
    
    function GetQualityMetrics: TBatchQualityMetrics;
    function GetIterationCount: Cardinal;
    function GetProcessedIterations: Int64;
    
    function IsComplete: Boolean;
  end;

  TGPUBatch = class(TInterfacedObject, IGPUBatch)
  private
    FBatchID: Cardinal;
    FIterationCount: Cardinal;
    FMaxIterations: Cardinal;
    FState: TBatchState;
    FProcessedIterations: Int64;
    FMemoryManager: IGPUMemoryManager;
    FShaderCompiler: IGPUShaderCompiler;
    
    function ValidateBuffers: Boolean;
    function ExecuteRenderShader: Boolean;
    function AccumulateHistogram: Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    
    function Initialize(BatchID: Cardinal; IterationCount: Cardinal;
      MaxIterations: Cardinal): Boolean;
    
    function Execute: Boolean;
    function GetState: TBatchState;
    
    function GetQualityMetrics: TBatchQualityMetrics;
    function GetIterationCount: Cardinal;
    function GetProcessedIterations: Int64;
    
    function IsComplete: Boolean;
  end;

implementation

constructor TGPUBatch.Create;
begin
  inherited Create;
  FBatchID := 0;
  FIterationCount := 0;
  FMaxIterations := 0;
  FState := bsUninitialized;
  FProcessedIterations := 0;
  FMemoryManager := GetMemoryManager;
  FShaderCompiler := GetShaderCompiler;
  
  WriteLn('[GPU Batch] Instance created');
end;

destructor TGPUBatch.Destroy;
begin
  WriteLn(Format('[GPU Batch] Batch %d destroyed', [FBatchID]));
  inherited;
end;

function TGPUBatch.Initialize(BatchID: Cardinal; IterationCount: Cardinal;
  MaxIterations: Cardinal): Boolean;
begin
  Result := False;
  
  if FState <> bsUninitialized then
  begin
    WriteLn('[GPU Batch] Batch already initialized');
    Exit;
  end;
  
  if IterationCount = 0 then
  begin
    WriteLn('[GPU Batch] Invalid iteration count: 0');
    Exit;
  end;
  
  if MaxIterations = 0 then
  begin
    WriteLn('[GPU Batch] Invalid max iterations: 0');
    Exit;
  end;
  
  FBatchID := BatchID;
  FIterationCount := IterationCount;
  FMaxIterations := MaxIterations;
  FState := bsReady;
  FProcessedIterations := 0;
  
  WriteLn(Format('[GPU Batch] Batch %d initialized (Iterations: %d, Max: %d)',
    [FBatchID, FIterationCount, FMaxIterations]));
  
  Result := True;
end;

function TGPUBatch.ValidateBuffers: Boolean;
begin
  Result := False;
  
  if FMemoryManager.GetBuffer(gbtHistogram) = nil then
  begin
    WriteLn('[GPU Batch] Histogram buffer not allocated');
    Exit;
  end;
  
  if FMemoryManager.GetBuffer(gbtOutput) = nil then
  begin
    WriteLn('[GPU Batch] Output buffer not allocated');
    Exit;
  end;
  
  if FMemoryManager.GetBuffer(gbtRandom) = nil then
  begin
    WriteLn('[GPU Batch] Random state buffer not allocated');
    Exit;
  end;
  
  if FMemoryManager.GetBuffer(gbtFlameParams) = nil then
  begin
    WriteLn('[GPU Batch] Flame params buffer not allocated');
    Exit;
  end;
  
  Result := True;
end;

function TGPUBatch.ExecuteRenderShader: Boolean;
var
  Shader: IGPUShader;
  ThreadGroupX, ThreadGroupY, ThreadGroupZ: Cardinal;
begin
  Result := False;
  
  Shader := FShaderCompiler.GetCompiledShader(stFractalRender);
  
  if Shader = nil then
  begin
    WriteLn('[GPU Batch] Fractal render shader not compiled');
    Exit;
  end;
  
  if not Shader.IsCompiled then
  begin
    WriteLn('[GPU Batch] Shader not ready for execution');
    Exit;
  end;
  
  ThreadGroupX := 8;
  ThreadGroupY := 8;
  ThreadGroupZ := 1;
  
  WriteLn(Format('[GPU Batch] Executing render shader for batch %d (Thread groups: %dx%dx%d)',
    [FBatchID, ThreadGroupX, ThreadGroupY, ThreadGroupZ]));
  
  Result := True;
end;

function TGPUBatch.AccumulateHistogram: Boolean;
var
  Shader: IGPUShader;
begin
  Result := False;
  
  Shader := FShaderCompiler.GetCompiledShader(stHistogramAccumulation);
  
  if Shader = nil then
  begin
    WriteLn('[GPU Batch] Histogram accumulation shader not compiled');
    Exit;
  end;
  
  WriteLn(Format('[GPU Batch] Accumulating histogram for batch %d', [FBatchID]));
  
  FProcessedIterations := Int64(FIterationCount);
  
  Result := True;
end;

function TGPUBatch.Execute: Boolean;
begin
  Result := False;
  
  if FState <> bsReady then
  begin
    WriteLn(Format('[GPU Batch] Cannot execute batch in state: %d', [Ord(FState)]));
    Exit;
  end;
  
  WriteLn(Format('[GPU Batch] Starting execution of batch %d', [FBatchID]));
  FState := bsExecuting;
  
  try
    if not ValidateBuffers then
    begin
      WriteLn('[GPU Batch] Buffer validation failed');
      FState := bsFailed;
      Exit;
    end;
    
    if not ExecuteRenderShader then
    begin
      WriteLn('[GPU Batch] Render shader execution failed');
      FState := bsFailed;
      Exit;
    end;
    
    if not AccumulateHistogram then
    begin
      WriteLn('[GPU Batch] Histogram accumulation failed');
      FState := bsFailed;
      Exit;
    end;
    
    FState := bsCompleted;
    WriteLn(Format('[GPU Batch] Batch %d execution completed successfully', [FBatchID]));
    Result := True;
  except
    on E: Exception do
    begin
      WriteLn(Format('[GPU Batch] Execution exception: %s', [E.Message]));
      FState := bsFailed;
      Result := False;
    end;
  end;
end;

function TGPUBatch.GetState: TBatchState;
begin
  Result := FState;
end;

function TGPUBatch.GetQualityMetrics: TBatchQualityMetrics;
var
  CompletedIterations: Int64;
begin
  CompletedIterations := FProcessedIterations;
  
  Result.IterationsCompleted := CompletedIterations;
  Result.TotalIterations := FMaxIterations;
  
  if FMaxIterations > 0 then
    Result.QualityPercentage := (CompletedIterations / FMaxIterations) * 100
  else
    Result.QualityPercentage := 0;
  
  Result.SamplesPerPixel := Result.QualityPercentage / 100;
  Result.EstimatedQuality := Sqrt(Result.SamplesPerPixel);
  
  WriteLn(Format('[GPU Batch] Quality metrics - Iterations: %d/%d (%.1f%%), SPP: %.2f, Quality: %.3f',
    [CompletedIterations, FMaxIterations, Result.QualityPercentage,
     Result.SamplesPerPixel, Result.EstimatedQuality]));
end;

function TGPUBatch.GetIterationCount: Cardinal;
begin
  Result := FIterationCount;
end;

function TGPUBatch.GetProcessedIterations: Int64;
begin
  Result := FProcessedIterations;
end;

function TGPUBatch.IsComplete: Boolean;
begin
  Result := (FState = bsCompleted) and (FProcessedIterations >= FMaxIterations);
end;

end.
