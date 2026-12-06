unit GPURenderingCheckpoint;

interface

uses
  SysUtils,
  GPUError,
  GPUMemory,
  GPUHistogramAccumulation;

type
  TCheckpointID = type Cardinal;

  TCheckpointMetadata = record
    CheckpointID: TCheckpointID;
    Timestamp: Int64;
    IterationsCompleted: Int64;
    TotalIterations: Int64;
    QualityPercentage: Double;
    IsValid: Boolean;
  end;

  TRNGState = record
    Seed: UInt64;
    State: array [0..15] of UInt32;
  end;

  IGPURenderingCheckpoint = interface
    function Create(CheckpointID: TCheckpointID; IterationsCompleted: Int64;
      TotalIterations: Int64): Boolean;
    
    function SaveHistogramState(HistogramBuffer: IGPUBuffer): Boolean;
    function SaveRNGState(const RNGState: TRNGState): Boolean;
    function SaveFlameParameters(FlameParamsBuffer: IGPUBuffer): Boolean;
    
    function LoadHistogramState(HistogramBuffer: IGPUBuffer): Boolean;
    function LoadRNGState(out RNGState: TRNGState): Boolean;
    function LoadFlameParameters(FlameParamsBuffer: IGPUBuffer): Boolean;
    
    function GetMetadata: TCheckpointMetadata;
    function IsValid: Boolean;
  end;

  TGPURenderingCheckpoint = class(TInterfacedObject, IGPURenderingCheckpoint)
  private
    FCheckpointID: TCheckpointID;
    FTimestamp: Int64;
    FIterationsCompleted: Int64;
    FTotalIterations: Int64;
    FQualityPercentage: Double;
    FIsValid: Boolean;
    
    FHistogramData: Pointer;
    FHistogramSize: Cardinal;
    
    FRNGState: TRNGState;
    FRNGStateValid: Boolean;
    
    FFlameParamsData: Pointer;
    FFlameParamsSize: Cardinal;
  public
    constructor Create;
    destructor Destroy; override;
    
    function CreateCheckpoint(CheckpointID: TCheckpointID; IterationsCompleted: Int64;
      TotalIterations: Int64): Boolean;
    
    function SaveHistogramState(HistogramBuffer: IGPUBuffer): Boolean;
    function SaveRNGState(const RNGState: TRNGState): Boolean;
    function SaveFlameParameters(FlameParamsBuffer: IGPUBuffer): Boolean;
    
    function LoadHistogramState(HistogramBuffer: IGPUBuffer): Boolean;
    function LoadRNGState(out RNGState: TRNGState): Boolean;
    function LoadFlameParameters(FlameParamsBuffer: IGPUBuffer): Boolean;
    
    function GetMetadata: TCheckpointMetadata;
    function IsValid: Boolean;
  end;

  IGPUCheckpointManager = interface
    function Initialize: Boolean;
    function Shutdown: Boolean;
    
    function SaveCheckpoint(CheckpointID: TCheckpointID; IterationsCompleted: Int64;
      TotalIterations: Int64): IGPURenderingCheckpoint;
    function LoadCheckpoint(CheckpointID: TCheckpointID): IGPURenderingCheckpoint;
    
    function GetLatestCheckpoint: IGPURenderingCheckpoint;
    function DeleteCheckpoint(CheckpointID: TCheckpointID): Boolean;
    function ClearAllCheckpoints: Boolean;
    
    function GetCheckpointCount: Cardinal;
  end;

  TGPUCheckpointManager = class(TInterfacedObject, IGPUCheckpointManager)
  private
    FCheckpoints: array of IGPURenderingCheckpoint;
    FCheckpointCount: Cardinal;
    FLatestCheckpoint: IGPURenderingCheckpoint;
    FInitialized: Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    
    function Initialize: Boolean;
    function Shutdown: Boolean;
    
    function SaveCheckpoint(CheckpointID: TCheckpointID; IterationsCompleted: Int64;
      TotalIterations: Int64): IGPURenderingCheckpoint;
    function LoadCheckpoint(CheckpointID: TCheckpointID): IGPURenderingCheckpoint;
    
    function GetLatestCheckpoint: IGPURenderingCheckpoint;
    function DeleteCheckpoint(CheckpointID: TCheckpointID): Boolean;
    function ClearAllCheckpoints: Boolean;
    
    function GetCheckpointCount: Cardinal;
  end;

function GetCheckpointManager: IGPUCheckpointManager;

implementation

var
  GCheckpointManagerInstance: IGPUCheckpointManager;

function GetCheckpointManager: IGPUCheckpointManager;
begin
  if GCheckpointManagerInstance = nil then
    GCheckpointManagerInstance := TGPUCheckpointManager.Create;
  Result := GCheckpointManagerInstance;
end;

constructor TGPURenderingCheckpoint.Create;
begin
  inherited Create;
  FCheckpointID := 0;
  FTimestamp := 0;
  FIterationsCompleted := 0;
  FTotalIterations := 0;
  FQualityPercentage := 0;
  FIsValid := False;
  
  FHistogramData := nil;
  FHistogramSize := 0;
  
  FRNGStateValid := False;
  FillChar(FRNGState, SizeOf(TRNGState), 0);
  
  FFlameParamsData := nil;
  FFlameParamsSize := 0;
  
  WriteLn('[GPU Checkpoint] Instance created');
end;

destructor TGPURenderingCheckpoint.Destroy;
begin
  if FHistogramData <> nil then
  begin
    FreeMem(FHistogramData);
    FHistogramData := nil;
  end;
  
  if FFlameParamsData <> nil then
  begin
    FreeMem(FFlameParamsData);
    FFlameParamsData := nil;
  end;
  
  WriteLn('[GPU Checkpoint] Instance destroyed');
  inherited;
end;

function TGPURenderingCheckpoint.CreateCheckpoint(CheckpointID: TCheckpointID;
  IterationsCompleted: Int64; TotalIterations: Int64): Boolean;
begin
  Result := False;
  
  if TotalIterations <= 0 then
  begin
    WriteLn('[GPU Checkpoint] Invalid total iterations');
    Exit;
  end;
  
  if IterationsCompleted > TotalIterations then
  begin
    WriteLn('[GPU Checkpoint] Iterations completed exceeds total');
    Exit;
  end;
  
  FCheckpointID := CheckpointID;
  FTimestamp := GetTickCount64;
  FIterationsCompleted := IterationsCompleted;
  FTotalIterations := TotalIterations;
  
  if TotalIterations > 0 then
    FQualityPercentage := (IterationsCompleted / TotalIterations) * 100
  else
    FQualityPercentage := 0;
  
  WriteLn(Format('[GPU Checkpoint] Created checkpoint %d (Iterations: %d/%d, Quality: %.1f%%)',
    [CheckpointID, IterationsCompleted, TotalIterations, FQualityPercentage]));
  
  Result := True;
end;

function TGPURenderingCheckpoint.SaveHistogramState(HistogramBuffer: IGPUBuffer): Boolean;
var
  SourcePtr: Pointer;
begin
  Result := False;
  
  if HistogramBuffer = nil then
  begin
    WriteLn('[GPU Checkpoint] Histogram buffer is nil');
    Exit;
  end;
  
  if HistogramBuffer.GetState <> gbsAllocated then
  begin
    WriteLn('[GPU Checkpoint] Histogram buffer not allocated');
    Exit;
  end;
  
  if FHistogramData <> nil then
  begin
    FreeMem(FHistogramData);
    FHistogramData := nil;
  end;
  
  FHistogramSize := HistogramBuffer.GetSize;
  
  GetMem(FHistogramData, FHistogramSize);
  
  if FHistogramData = nil then
  begin
    WriteLn('[GPU Checkpoint] Failed to allocate memory for histogram');
    Exit;
  end;
  
  SourcePtr := HistogramBuffer.GetMappedPointer;
  
  if SourcePtr = nil then
  begin
    WriteLn('[GPU Checkpoint] Histogram buffer not mapped');
    FreeMem(FHistogramData);
    FHistogramData := nil;
    Exit;
  end;
  
  Move(SourcePtr^, FHistogramData^, FHistogramSize);
  
  WriteLn(Format('[GPU Checkpoint] Histogram saved (%.2f MB)',
    [FHistogramSize / 1024 / 1024]));
  
  Result := True;
end;

function TGPURenderingCheckpoint.SaveRNGState(const RNGState: TRNGState): Boolean;
begin
  FRNGState := RNGState;
  FRNGStateValid := True;
  
  WriteLn(Format('[GPU Checkpoint] RNG state saved (Seed: %d)', [RNGState.Seed]));
  Result := True;
end;

function TGPURenderingCheckpoint.SaveFlameParameters(FlameParamsBuffer: IGPUBuffer): Boolean;
var
  SourcePtr: Pointer;
begin
  Result := False;
  
  if FlameParamsBuffer = nil then
  begin
    WriteLn('[GPU Checkpoint] Flame params buffer is nil');
    Exit;
  end;
  
  if FlameParamsBuffer.GetState <> gbsAllocated then
  begin
    WriteLn('[GPU Checkpoint] Flame params buffer not allocated');
    Exit;
  end;
  
  if FFlameParamsData <> nil then
  begin
    FreeMem(FFlameParamsData);
    FFlameParamsData := nil;
  end;
  
  FFlameParamsSize := FlameParamsBuffer.GetSize;
  
  GetMem(FFlameParamsData, FFlameParamsSize);
  
  if FFlameParamsData = nil then
  begin
    WriteLn('[GPU Checkpoint] Failed to allocate memory for flame params');
    Exit;
  end;
  
  SourcePtr := FlameParamsBuffer.GetMappedPointer;
  
  if SourcePtr = nil then
  begin
    WriteLn('[GPU Checkpoint] Flame params buffer not mapped');
    FreeMem(FFlameParamsData);
    FFlameParamsData := nil;
    Exit;
  end;
  
  Move(SourcePtr^, FFlameParamsData^, FFlameParamsSize);
  
  FIsValid := True;
  
  WriteLn(Format('[GPU Checkpoint] Flame parameters saved (%.2f KB)',
    [FFlameParamsSize / 1024]));
  
  Result := True;
end;

function TGPURenderingCheckpoint.LoadHistogramState(HistogramBuffer: IGPUBuffer): Boolean;
var
  DestPtr: Pointer;
begin
  Result := False;
  
  if HistogramBuffer = nil then
  begin
    WriteLn('[GPU Checkpoint] Histogram buffer is nil');
    Exit;
  end;
  
  if FHistogramData = nil then
  begin
    WriteLn('[GPU Checkpoint] No histogram data to restore');
    Exit;
  end;
  
  if HistogramBuffer.GetSize <> FHistogramSize then
  begin
    WriteLn('[GPU Checkpoint] Histogram buffer size mismatch');
    Exit;
  end;
  
  DestPtr := HistogramBuffer.GetMappedPointer;
  
  if DestPtr = nil then
  begin
    WriteLn('[GPU Checkpoint] Histogram buffer not mapped');
    Exit;
  end;
  
  Move(FHistogramData^, DestPtr^, FHistogramSize);
  
  WriteLn('[GPU Checkpoint] Histogram restored');
  Result := True;
end;

function TGPURenderingCheckpoint.LoadRNGState(out RNGState: TRNGState): Boolean;
begin
  Result := False;
  
  if not FRNGStateValid then
  begin
    WriteLn('[GPU Checkpoint] No RNG state to restore');
    Exit;
  end;
  
  RNGState := FRNGState;
  
  WriteLn('[GPU Checkpoint] RNG state restored');
  Result := True;
end;

function TGPURenderingCheckpoint.LoadFlameParameters(FlameParamsBuffer: IGPUBuffer): Boolean;
var
  DestPtr: Pointer;
begin
  Result := False;
  
  if FlameParamsBuffer = nil then
  begin
    WriteLn('[GPU Checkpoint] Flame params buffer is nil');
    Exit;
  end;
  
  if FFlameParamsData = nil then
  begin
    WriteLn('[GPU Checkpoint] No flame parameters to restore');
    Exit;
  end;
  
  if FlameParamsBuffer.GetSize <> FFlameParamsSize then
  begin
    WriteLn('[GPU Checkpoint] Flame params buffer size mismatch');
    Exit;
  end;
  
  DestPtr := FlameParamsBuffer.GetMappedPointer;
  
  if DestPtr = nil then
  begin
    WriteLn('[GPU Checkpoint] Flame params buffer not mapped');
    Exit;
  end;
  
  Move(FFlameParamsData^, DestPtr^, FFlameParamsSize);
  
  WriteLn('[GPU Checkpoint] Flame parameters restored');
  Result := True;
end;

function TGPURenderingCheckpoint.GetMetadata: TCheckpointMetadata;
begin
  Result.CheckpointID := FCheckpointID;
  Result.Timestamp := FTimestamp;
  Result.IterationsCompleted := FIterationsCompleted;
  Result.TotalIterations := FTotalIterations;
  Result.QualityPercentage := FQualityPercentage;
  Result.IsValid := FIsValid;
end;

function TGPURenderingCheckpoint.IsValid: Boolean;
begin
  Result := FIsValid;
end;

constructor TGPUCheckpointManager.Create;
begin
  inherited Create;
  FCheckpointCount := 0;
  FLatestCheckpoint := nil;
  FInitialized := False;
  SetLength(FCheckpoints, 10);
  
  WriteLn('[GPU Checkpoint Manager] Instance created');
end;

destructor TGPUCheckpointManager.Destroy;
begin
  if FInitialized then
    ClearAllCheckpoints;
  
  SetLength(FCheckpoints, 0);
  inherited;
end;

function TGPUCheckpointManager.Initialize: Boolean;
begin
  Result := False;
  
  if FInitialized then
  begin
    WriteLn('[GPU Checkpoint Manager] Already initialized');
    Result := True;
    Exit;
  end;
  
  WriteLn('[GPU Checkpoint Manager] Initializing...');
  
  FCheckpointCount := 0;
  FLatestCheckpoint := nil;
  FInitialized := True;
  
  WriteLn('[GPU Checkpoint Manager] Initialization complete');
  Result := True;
end;

function TGPUCheckpointManager.Shutdown: Boolean;
begin
  Result := False;
  
  if not FInitialized then
  begin
    WriteLn('[GPU Checkpoint Manager] Not initialized');
    Exit;
  end;
  
  WriteLn('[GPU Checkpoint Manager] Shutting down...');
  
  ClearAllCheckpoints;
  FLatestCheckpoint := nil;
  FInitialized := False;
  
  WriteLn('[GPU Checkpoint Manager] Shutdown complete');
  Result := True;
end;

function TGPUCheckpointManager.SaveCheckpoint(CheckpointID: TCheckpointID;
  IterationsCompleted: Int64; TotalIterations: Int64): IGPURenderingCheckpoint;
var
  Checkpoint: TGPURenderingCheckpoint;
begin
  Result := nil;
  
  if not FInitialized then
  begin
    WriteLn('[GPU Checkpoint Manager] Not initialized');
    Exit;
  end;
  
  Checkpoint := TGPURenderingCheckpoint.Create;
  
  if not Checkpoint.CreateCheckpoint(CheckpointID, IterationsCompleted, TotalIterations) then
  begin
    WriteLn('[GPU Checkpoint Manager] Failed to create checkpoint');
    Checkpoint.Free;
    Exit;
  end;
  
  if FCheckpointCount >= Cardinal(Length(FCheckpoints)) then
    SetLength(FCheckpoints, FCheckpointCount + 10);
  
  FCheckpoints[FCheckpointCount] := Checkpoint;
  Inc(FCheckpointCount);
  FLatestCheckpoint := Checkpoint;
  
  WriteLn(Format('[GPU Checkpoint Manager] Checkpoint saved (ID: %d, Count: %d)',
    [CheckpointID, FCheckpointCount]));
  
  Result := Checkpoint;
end;

function TGPUCheckpointManager.LoadCheckpoint(CheckpointID: TCheckpointID): IGPURenderingCheckpoint;
var
  I: Cardinal;
begin
  Result := nil;
  
  if not FInitialized then
  begin
    WriteLn('[GPU Checkpoint Manager] Not initialized');
    Exit;
  end;
  
  for I := 0 to FCheckpointCount - 1 do
  begin
    if FCheckpoints[I].GetMetadata.CheckpointID = CheckpointID then
    begin
      Result := FCheckpoints[I];
      WriteLn(Format('[GPU Checkpoint Manager] Checkpoint loaded (ID: %d)',
        [CheckpointID]));
      Exit;
    end;
  end;
  
  WriteLn(Format('[GPU Checkpoint Manager] Checkpoint not found (ID: %d)',
    [CheckpointID]));
end;

function TGPUCheckpointManager.GetLatestCheckpoint: IGPURenderingCheckpoint;
begin
  Result := FLatestCheckpoint;
  
  if Result <> nil then
    WriteLn('[GPU Checkpoint Manager] Latest checkpoint retrieved')
  else
    WriteLn('[GPU Checkpoint Manager] No checkpoints available');
end;

function TGPUCheckpointManager.DeleteCheckpoint(CheckpointID: TCheckpointID): Boolean;
var
  I: Cardinal;
begin
  Result := False;
  
  if not FInitialized then
  begin
    WriteLn('[GPU Checkpoint Manager] Not initialized');
    Exit;
  end;
  
  for I := 0 to FCheckpointCount - 1 do
  begin
    if FCheckpoints[I].GetMetadata.CheckpointID = CheckpointID then
    begin
      if I < FCheckpointCount - 1 then
        Move(FCheckpoints[I + 1], FCheckpoints[I],
          (FCheckpointCount - I - 1) * SizeOf(IGPURenderingCheckpoint));
      
      Dec(FCheckpointCount);
      
      if FLatestCheckpoint.GetMetadata.CheckpointID = CheckpointID then
        if FCheckpointCount > 0 then
          FLatestCheckpoint := FCheckpoints[FCheckpointCount - 1]
        else
          FLatestCheckpoint := nil;
      
      WriteLn(Format('[GPU Checkpoint Manager] Checkpoint deleted (ID: %d)',
        [CheckpointID]));
      
      Result := True;
      Exit;
    end;
  end;
  
  WriteLn(Format('[GPU Checkpoint Manager] Checkpoint not found (ID: %d)',
    [CheckpointID]));
end;

function TGPUCheckpointManager.ClearAllCheckpoints: Boolean;
begin
  WriteLn('[GPU Checkpoint Manager] Clearing all checkpoints...');
  
  FCheckpointCount := 0;
  FLatestCheckpoint := nil;
  
  WriteLn('[GPU Checkpoint Manager] All checkpoints cleared');
  Result := True;
end;

function TGPUCheckpointManager.GetCheckpointCount: Cardinal;
begin
  Result := FCheckpointCount;
end;

end.
