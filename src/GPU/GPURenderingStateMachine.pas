unit GPURenderingStateMachine;

interface

uses
  SysUtils, Windows, StrUtils,
  GPUError,
  GPUIntegration,
  GPURenderingCheckpoint;

type
  TRenderControlSignal = (
    rcsNone,
    rcsPause,
    rcsResume,
    rcsStop,
    rcsCheckpoint
  );

  IGPURenderingController = interface
    function ProcessControlSignal(Signal: TRenderControlSignal): Boolean;
    function GetCurrentSignal: TRenderControlSignal;
    function HasPendingSignal: Boolean;
    function ClearSignal: Boolean;
  end;

  TGPURenderingController = class(TInterfacedObject, IGPURenderingController)
  private
    FCurrentSignal: TRenderControlSignal;
    FPreviousSignal: TRenderControlSignal;
    FSignalTimestamp: Int64;
  public
    constructor Create;
    destructor Destroy; override;
    
    function ProcessControlSignal(Signal: TRenderControlSignal): Boolean;
    function GetCurrentSignal: TRenderControlSignal;
    function HasPendingSignal: Boolean;
    function ClearSignal: Boolean;
  end;

  IGPURenderingStateMachine = interface
    function Initialize: Boolean;
    function Shutdown: Boolean;
    
    function HandleControlSignal(Signal: TRenderControlSignal): Boolean;
    function Update: Boolean;
    
    function IsPaused: Boolean;
    function IsRendering: Boolean;
    function IsStopped: Boolean;
    
    function SaveState: IGPURenderingCheckpoint;
    function RestoreState(Checkpoint: IGPURenderingCheckpoint): Boolean;
    
    function GetStateInfo: string;
  end;

  TGPURenderingStateMachine = class(TInterfacedObject, IGPURenderingStateMachine)
  private
    FIntegration: IGPUIntegration;
    FController: IGPURenderingController;
    FCheckpointManager: IGPUCheckpointManager;
    FCurrentCheckpoint: IGPURenderingCheckpoint;
    
    FIsRendering: Boolean;
    FIsPaused: Boolean;
    FIsStopped: Boolean;
    FIterationsCompleted: Int64;
    FMaxIterations: Int64;
    FCheckpointCounter: Cardinal;
    
    function TransitionToRendering: Boolean;
    function TransitionToPaused: Boolean;
    function TransitionToResumed: Boolean;
    function TransitionToStopped: Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    
    function Initialize: Boolean;
    function Shutdown: Boolean;
    
    function HandleControlSignal(Signal: TRenderControlSignal): Boolean;
    function Update: Boolean;
    
    function IsPaused: Boolean;
    function IsRendering: Boolean;
    function IsStopped: Boolean;
    
    function SaveState: IGPURenderingCheckpoint;
    function RestoreState(Checkpoint: IGPURenderingCheckpoint): Boolean;
    
    function GetStateInfo: string;
  end;

function GetRenderingStateMachine: IGPURenderingStateMachine;

implementation

var
  GRenderingStateMachineInstance: IGPURenderingStateMachine;

function GetRenderingStateMachine: IGPURenderingStateMachine;
begin
  if GRenderingStateMachineInstance = nil then
    GRenderingStateMachineInstance := TGPURenderingStateMachine.Create;
  Result := GRenderingStateMachineInstance;
end;

constructor TGPURenderingController.Create;
begin
  inherited Create;
  FCurrentSignal := rcsNone;
  FPreviousSignal := rcsNone;
  FSignalTimestamp := 0;
  
  WriteLn('[GPU Rendering Controller] Instance created');
end;

destructor TGPURenderingController.Destroy;
begin
  WriteLn('[GPU Rendering Controller] Instance destroyed');
  inherited;
end;

function TGPURenderingController.ProcessControlSignal(Signal: TRenderControlSignal): Boolean;
begin
  FPreviousSignal := FCurrentSignal;
  FCurrentSignal := Signal;
  FSignalTimestamp := GetTickCount64;
  
  case Signal of
    rcsNone: WriteLn('[GPU Rendering Controller] Signal: NONE');
    rcsPause: WriteLn('[GPU Rendering Controller] Signal: PAUSE');
    rcsResume: WriteLn('[GPU Rendering Controller] Signal: RESUME');
    rcsStop: WriteLn('[GPU Rendering Controller] Signal: STOP');
    rcsCheckpoint: WriteLn('[GPU Rendering Controller] Signal: CHECKPOINT');
  end;
  
  Result := True;
end;

function TGPURenderingController.GetCurrentSignal: TRenderControlSignal;
begin
  Result := FCurrentSignal;
end;

function TGPURenderingController.HasPendingSignal: Boolean;
begin
  Result := FCurrentSignal <> rcsNone;
end;

function TGPURenderingController.ClearSignal: Boolean;
begin
  WriteLn('[GPU Rendering Controller] Signal cleared');
  FCurrentSignal := rcsNone;
  Result := True;
end;

constructor TGPURenderingStateMachine.Create;
begin
  inherited Create;
  FIntegration := GetGPUIntegration;
  FController := TGPURenderingController.Create;
  FCheckpointManager := GetCheckpointManager;
  FCurrentCheckpoint := nil;
  
  FIsRendering := False;
  FIsPaused := False;
  FIsStopped := False;
  FIterationsCompleted := 0;
  FMaxIterations := 0;
  FCheckpointCounter := 0;
  
  WriteLn('[GPU Rendering State Machine] Instance created');
end;

destructor TGPURenderingStateMachine.Destroy;
begin
  if FIntegration <> nil then
  begin
    FIntegration.Shutdown;
  end;
  
  inherited;
end;

function TGPURenderingStateMachine.Initialize: Boolean;
begin
  Result := False;
  
  WriteLn('[GPU Rendering State Machine] Initializing...');
  
  if not FCheckpointManager.Initialize then
  begin
    WriteLn('[GPU Rendering State Machine] Failed to initialize checkpoint manager');
    Exit;
  end;
  
  WriteLn('[GPU Rendering State Machine] Initialization complete');
  Result := True;
end;

function TGPURenderingStateMachine.Shutdown: Boolean;
begin
  Result := False;
  
  WriteLn('[GPU Rendering State Machine] Shutting down...');
  
  if FCheckpointManager.Shutdown then
  begin
    WriteLn('[GPU Rendering State Machine] Shutdown complete');
    Result := True;
  end;
end;

function TGPURenderingStateMachine.TransitionToRendering: Boolean;
begin
  WriteLn('[GPU Rendering State Machine] Transitioning to RENDERING');
  
  FIsRendering := True;
  FIsPaused := False;
  FIsStopped := False;
  
  Result := True;
end;

function TGPURenderingStateMachine.TransitionToPaused: Boolean;
begin
  WriteLn('[GPU Rendering State Machine] Transitioning to PAUSED');
  
  if not FIsRendering then
  begin
    WriteLn('[GPU Rendering State Machine] Not rendering, cannot pause');
    Result := False;
    Exit;
  end;
  
  FIsRendering := False;
  FIsPaused := True;
  
  Result := True;
end;

function TGPURenderingStateMachine.TransitionToResumed: Boolean;
begin
  WriteLn('[GPU Rendering State Machine] Transitioning to RESUMED');
  
  if not FIsPaused then
  begin
    WriteLn('[GPU Rendering State Machine] Not paused, cannot resume');
    Result := False;
    Exit;
  end;
  
  FIsRendering := True;
  FIsPaused := False;
  
  Result := True;
end;

function TGPURenderingStateMachine.TransitionToStopped: Boolean;
begin
  WriteLn('[GPU Rendering State Machine] Transitioning to STOPPED');
  
  FIsRendering := False;
  FIsPaused := False;
  FIsStopped := True;
  
  Result := True;
end;

function TGPURenderingStateMachine.HandleControlSignal(Signal: TRenderControlSignal): Boolean;
begin
  Result := False;
  
  if not FController.ProcessControlSignal(Signal) then
    Exit;
  
  case Signal of
    rcsPause:
    begin
      if TransitionToPaused then
      begin
        if FIntegration.PauseRendering then
        begin
          WriteLn('[GPU Rendering State Machine] Pause handled successfully');
          Result := True;
        end;
      end;
    end;
    
    rcsResume:
    begin
      if TransitionToResumed then
      begin
        if FIntegration.ResumeRendering then
        begin
          WriteLn('[GPU Rendering State Machine] Resume handled successfully');
          Result := True;
        end;
      end;
    end;
    
    rcsStop:
    begin
      if TransitionToStopped then
      begin
        if FIntegration.StopRendering then
        begin
          WriteLn('[GPU Rendering State Machine] Stop handled successfully');
          Result := True;
        end;
      end;
    end;
    
    rcsCheckpoint:
    begin
      FCurrentCheckpoint := SaveState;
      Result := FCurrentCheckpoint <> nil;
      if Result then
        WriteLn('[GPU Rendering State Machine] Checkpoint handled successfully');
    end;
  end;
  
  FController.ClearSignal;
end;

function TGPURenderingStateMachine.Update: Boolean;
begin
  if FController.HasPendingSignal then
  begin
    Result := HandleControlSignal(FController.GetCurrentSignal);
  end
  else
  begin
    Result := True;
  end;
end;

function TGPURenderingStateMachine.IsPaused: Boolean;
begin
  Result := FIsPaused;
end;

function TGPURenderingStateMachine.IsRendering: Boolean;
begin
  Result := FIsRendering;
end;

function TGPURenderingStateMachine.IsStopped: Boolean;
begin
  Result := FIsStopped;
end;

function TGPURenderingStateMachine.SaveState: IGPURenderingCheckpoint;
var
  Checkpoint: IGPURenderingCheckpoint;
begin
  Result := nil;
  
  WriteLn('[GPU Rendering State Machine] Saving rendering state...');
  
  Checkpoint := FCheckpointManager.SaveCheckpoint(FCheckpointCounter,
    FIterationsCompleted, FMaxIterations);
  
  if Checkpoint = nil then
  begin
    WriteLn('[GPU Rendering State Machine] Failed to create checkpoint');
    Exit;
  end;
  
  Inc(FCheckpointCounter);
  FCurrentCheckpoint := Checkpoint;
  
  WriteLn('[GPU Rendering State Machine] State saved to checkpoint');
  Result := Checkpoint;
end;

function TGPURenderingStateMachine.RestoreState(Checkpoint: IGPURenderingCheckpoint): Boolean;
begin
  Result := False;
  
  if Checkpoint = nil then
  begin
    WriteLn('[GPU Rendering State Machine] Checkpoint is nil');
    Exit;
  end;
  
  if not Checkpoint.IsValid then
  begin
    WriteLn('[GPU Rendering State Machine] Checkpoint not valid');
    Exit;
  end;
  
  WriteLn('[GPU Rendering State Machine] Restoring rendering state from checkpoint...');
  
  FCurrentCheckpoint := Checkpoint;
  
  WriteLn('[GPU Rendering State Machine] State restored from checkpoint');
  Result := True;
end;

function TGPURenderingStateMachine.GetStateInfo: string;
begin
  Result := Format(
    'GPU Rendering State Machine%s' +
    '  Rendering: %s%s' +
    '  Paused: %s%s' +
    '  Stopped: %s%s' +
    '  Iterations: %d / %d%s' +
    '  Checkpoints: %d',
    [sLineBreak,
     IfThen(FIsRendering, 'Yes', 'No'), sLineBreak,
     IfThen(FIsPaused, 'Yes', 'No'), sLineBreak,
     IfThen(FIsStopped, 'Yes', 'No'), sLineBreak,
     FIterationsCompleted, FMaxIterations, sLineBreak,
     FCheckpointManager.GetCheckpointCount]);
  
  WriteLn('[GPU Rendering State Machine] State info retrieved');
end;

end.
