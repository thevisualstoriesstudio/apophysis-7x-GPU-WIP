unit GPUProgressiveRenderer;

interface

uses
  SysUtils, Math,
  Generics.Collections,
  GPUError,
  GPUIntegration,
  GPUBatch;

type
  TRenderingState = (
    rsUninitialized,
    rsIdle,
    rsRendering,
    rsPaused,
    rsStopped
  );

  TRenderingProgress = record
    TotalIterations: Int64;
    CompletedIterations: Int64;
    QualityPercentage: Double;
    SamplesPerPixel: Double;
    EstimatedQuality: Double;
    BatchCount: Cardinal;
    CompletedBatches: Cardinal;
  end;

  TRenderCompleteCallback = procedure of object;

  IGPUProgressiveRenderer = interface
    function Initialize(MaxIterations: Cardinal; BatchSize: Cardinal): Boolean;
    function Shutdown: Boolean;
    
    function StartRendering: Boolean;
    function RenderNextBatch: Boolean;
    function PauseRendering: Boolean;
    function ResumeRendering: Boolean;
    function StopRendering: Boolean;
    
    function GetState: TRenderingState;
    function GetProgress: TRenderingProgress;
    function IsComplete: Boolean;
    
    procedure SetOnRenderComplete(Callback: TRenderCompleteCallback);
  end;

  TGPUProgressiveRenderer = class(TInterfacedObject, IGPUProgressiveRenderer)
  private
    FIntegration: IGPUIntegration;
    FState: TRenderingState;
    FMaxIterations: Cardinal;
    FBatchSize: Cardinal;
    FCompletedIterations: Int64;
    FBatchCount: Cardinal;
    FCompletedBatches: Cardinal;
    FBatchList: TList<IGPUBatch>;
    FOnRenderComplete: TRenderCompleteCallback;
    
    procedure AddBatch(Batch: IGPUBatch);
    procedure ClearBatches;
  public
    constructor Create;
    destructor Destroy; override;
    
    function Initialize(MaxIterations: Cardinal; BatchSize: Cardinal): Boolean;
    function Shutdown: Boolean;
    
    function StartRendering: Boolean;
    function RenderNextBatch: Boolean;
    function PauseRendering: Boolean;
    function ResumeRendering: Boolean;
    function StopRendering: Boolean;
    
    function GetState: TRenderingState;
    function GetProgress: TRenderingProgress;
    function IsComplete: Boolean;
    
    procedure SetOnRenderComplete(Callback: TRenderCompleteCallback);
  end;

function GetProgressiveRenderer: IGPUProgressiveRenderer;

implementation

var
  GProgressiveRendererInstance: IGPUProgressiveRenderer;

function GetProgressiveRenderer: IGPUProgressiveRenderer;
begin
  if GProgressiveRendererInstance = nil then
    GProgressiveRendererInstance := TGPUProgressiveRenderer.Create;
  Result := GProgressiveRendererInstance;
end;

constructor TGPUProgressiveRenderer.Create;
begin
  inherited Create;
  FState := rsUninitialized;
  FMaxIterations := 0;
  FBatchSize := 0;
  FCompletedIterations := 0;
  FBatchCount := 0;
  FCompletedBatches := 0;
  FIntegration := GetGPUIntegration;
  FBatchList := TList<IGPUBatch>.Create;
  FOnRenderComplete := nil;
  
  WriteLn('[GPU Progressive Renderer] Instance created');
end;

destructor TGPUProgressiveRenderer.Destroy;
begin
  if FState <> rsUninitialized then
    Shutdown;
  
  ClearBatches;
  FBatchList.Free;
  
  inherited;
end;

procedure TGPUProgressiveRenderer.AddBatch(Batch: IGPUBatch);
begin
  if Batch <> nil then
  begin
    FBatchList.Add(Batch);
    WriteLn(Format('[GPU Progressive Renderer] Batch %d added to queue',
      [FBatchList.Count - 1]));
  end;
end;

procedure TGPUProgressiveRenderer.ClearBatches;
begin
  FBatchList.Clear;
  WriteLn('[GPU Progressive Renderer] Batch queue cleared');
end;

function TGPUProgressiveRenderer.Initialize(MaxIterations: Cardinal;
  BatchSize: Cardinal): Boolean;
begin
  Result := False;
  
  if FState <> rsUninitialized then
  begin
    WriteLn('[GPU Progressive Renderer] Already initialized');
    Exit;
  end;
  
  if MaxIterations = 0 then
  begin
    WriteLn('[GPU Progressive Renderer] Invalid max iterations');
    Exit;
  end;
  
  if BatchSize = 0 then
  begin
    WriteLn('[GPU Progressive Renderer] Invalid batch size');
    Exit;
  end;
  
  WriteLn(Format('[GPU Progressive Renderer] Initializing (MaxIter: %d, BatchSize: %d)',
    [MaxIterations, BatchSize]));
  
  if not FIntegration.Initialize then
  begin
    WriteLn('[GPU Progressive Renderer] Failed to initialize GPU integration');
    Exit;
  end;
  
  FMaxIterations := MaxIterations;
  FBatchSize := BatchSize;
  FCompletedIterations := 0;
  FBatchCount := MaxIterations div BatchSize;
  if (MaxIterations mod BatchSize) <> 0 then
    Inc(FBatchCount);
  FCompletedBatches := 0;
  
  FState := rsIdle;
  
  WriteLn(Format('[GPU Progressive Renderer] Initialized - %d batches planned',
    [FBatchCount]));
  
  Result := True;
end;

function TGPUProgressiveRenderer.Shutdown: Boolean;
begin
  Result := False;
  
  if FState = rsUninitialized then
  begin
    WriteLn('[GPU Progressive Renderer] Not initialized');
    Exit;
  end;
  
  WriteLn('[GPU Progressive Renderer] Shutting down...');
  
  try
    if FState = rsRendering then
      StopRendering;
    
    ClearBatches;
    
    if FIntegration.Shutdown then
    begin
      FState := rsUninitialized;
      FMaxIterations := 0;
      FBatchSize := 0;
      FCompletedIterations := 0;
      
      WriteLn('[GPU Progressive Renderer] Shutdown complete');
      Result := True;
    end;
  except
    on E: Exception do
      WriteLn(Format('[GPU Progressive Renderer] Shutdown exception: %s', [E.Message]));
  end;
end;

function TGPUProgressiveRenderer.StartRendering: Boolean;
begin
  Result := False;
  
  if FState = rsUninitialized then
  begin
    WriteLn('[GPU Progressive Renderer] Not initialized');
    Exit;
  end;
  
  if FState <> rsIdle then
  begin
    WriteLn('[GPU Progressive Renderer] Cannot start - invalid state');
    Exit;
  end;
  
  WriteLn('[GPU Progressive Renderer] Starting progressive rendering...');
  
  FState := rsRendering;
  FCompletedIterations := 0;
  FCompletedBatches := 0;
  
  Result := True;
end;

function TGPUProgressiveRenderer.RenderNextBatch: Boolean;
var
  Batch: IGPUBatch;
  BatchIterations: Cardinal;
  CurrentBatchID: Cardinal;
begin
  Result := False;
  
  if FState <> rsRendering then
  begin
    WriteLn('[GPU Progressive Renderer] Not rendering');
    Exit;
  end;
  
  if FCompletedBatches >= FBatchCount then
  begin
    WriteLn('[GPU Progressive Renderer] All batches completed');
    FState := rsIdle;
    
    if Assigned(FOnRenderComplete) then
      FOnRenderComplete;
    
    Exit;
  end;
  
  CurrentBatchID := FCompletedBatches;
  
  BatchIterations := FBatchSize;
  if (FCompletedBatches = FBatchCount - 1) and ((FMaxIterations mod FBatchSize) <> 0) then
    BatchIterations := FMaxIterations mod FBatchSize;
  
  WriteLn(Format('[GPU Progressive Renderer] Rendering batch %d/%d (Iterations: %d)',
    [CurrentBatchID + 1, FBatchCount, BatchIterations]));
  
  Batch := TGPUBatch.Create;
  
  if not Batch.Initialize(CurrentBatchID, BatchIterations, FMaxIterations) then
  begin
    WriteLn('[GPU Progressive Renderer] Failed to initialize batch');
    Exit;
  end;
  
  if not Batch.Execute then
  begin
    WriteLn('[GPU Progressive Renderer] Failed to execute batch');
    Exit;
  end;
  
  AddBatch(Batch);
  
  FCompletedIterations := Int64(FCompletedBatches + 1) * FBatchSize;
  if FCompletedIterations > FMaxIterations then
    FCompletedIterations := FMaxIterations;
  
  Inc(FCompletedBatches);
  
  Result := True;
end;

function TGPUProgressiveRenderer.PauseRendering: Boolean;
begin
  Result := False;
  
  if FState <> rsRendering then
  begin
    WriteLn('[GPU Progressive Renderer] Not rendering, cannot pause');
    Exit;
  end;
  
  WriteLn('[GPU Progressive Renderer] Pausing rendering...');
  
  if not FIntegration.PauseRendering then
  begin
    WriteLn('[GPU Progressive Renderer] Failed to pause GPU rendering');
    Exit;
  end;
  
  FState := rsPaused;
  WriteLn('[GPU Progressive Renderer] Rendering paused');
  
  Result := True;
end;

function TGPUProgressiveRenderer.ResumeRendering: Boolean;
begin
  Result := False;
  
  if FState <> rsPaused then
  begin
    WriteLn('[GPU Progressive Renderer] Not paused, cannot resume');
    Exit;
  end;
  
  WriteLn('[GPU Progressive Renderer] Resuming rendering...');
  
  if not FIntegration.ResumeRendering then
  begin
    WriteLn('[GPU Progressive Renderer] Failed to resume GPU rendering');
    Exit;
  end;
  
  FState := rsRendering;
  WriteLn('[GPU Progressive Renderer] Rendering resumed');
  
  Result := True;
end;

function TGPUProgressiveRenderer.StopRendering: Boolean;
begin
  Result := False;
  
  if FState = rsUninitialized then
  begin
    WriteLn('[GPU Progressive Renderer] Not initialized');
    Exit;
  end;
  
  if (FState <> rsRendering) and (FState <> rsPaused) then
  begin
    WriteLn('[GPU Progressive Renderer] Not rendering, nothing to stop');
    Exit;
  end;
  
  WriteLn('[GPU Progressive Renderer] Stopping rendering...');
  
  if not FIntegration.StopRendering then
  begin
    WriteLn('[GPU Progressive Renderer] Failed to stop GPU rendering');
    Exit;
  end;
  
  FState := rsStopped;
  WriteLn('[GPU Progressive Renderer] Rendering stopped');
  
  Result := True;
end;

function TGPUProgressiveRenderer.GetState: TRenderingState;
begin
  Result := FState;
end;

function TGPUProgressiveRenderer.GetProgress: TRenderingProgress;
begin
  Result.TotalIterations := FMaxIterations;
  Result.CompletedIterations := FCompletedIterations;
  Result.BatchCount := FBatchCount;
  Result.CompletedBatches := FCompletedBatches;
  
  if FMaxIterations > 0 then
    Result.QualityPercentage := (FCompletedIterations / FMaxIterations) * 100
  else
    Result.QualityPercentage := 0;
  
  Result.SamplesPerPixel := Result.QualityPercentage / 100;
  Result.EstimatedQuality := Sqrt(Result.SamplesPerPixel);
  
  WriteLn(Format('[GPU Progressive Renderer] Progress - %d/%d iterations (%.1f%%), '
    + 'Batch %d/%d, SPP: %.2f, Quality: %.3f',
    [Result.CompletedIterations, Result.TotalIterations, Result.QualityPercentage,
     Result.CompletedBatches, Result.BatchCount,
     Result.SamplesPerPixel, Result.EstimatedQuality]));
end;

function TGPUProgressiveRenderer.IsComplete: Boolean;
begin
  Result := (FState = rsIdle) and (FCompletedIterations >= FMaxIterations);
  
  if Result then
    WriteLn('[GPU Progressive Renderer] Rendering complete');
end;

procedure TGPUProgressiveRenderer.SetOnRenderComplete(Callback: TRenderCompleteCallback);
begin
  FOnRenderComplete := Callback;
  WriteLn('[GPU Progressive Renderer] Render complete callback registered');
end;

end.
