unit GPURenderingCallback;

{
  GPU Rendering Callback Handler for Apophysis 7X
  Handles progress updates and status callbacks from GPU renderer
}

interface

uses
  SysUtils, Classes, Forms, DateUtils;

type
  TGPURenderProgressEvent = procedure(Sender: TObject; ProgressPercent: Double;
                                       SamplesCompleted: Int64;
                                       EstimatedTimeRemaining: Integer) of object;
  
  TGPURenderStatusEvent = procedure(Sender: TObject; const Message: string) of object;
  
  TGPURenderCompleteEvent = procedure(Sender: TObject; Success: Boolean;
                                       const ErrorMessage: string) of object;

type
  TGPURenderingCallback = class
  private
    FOnProgress: TGPURenderProgressEvent;
    FOnStatus: TGPURenderStatusEvent;
    FOnComplete: TGPURenderCompleteEvent;
    FStartTime: TDateTime;
    FTotalSamples: Int64;
  public
    constructor Create;
    destructor Destroy; override;
    
    procedure OnRenderProgress(ProgressPercent: Double; SamplesCompleted: Int64);
    procedure OnRenderStatus(const Message: string);
    procedure OnRenderComplete(Success: Boolean; const ErrorMessage: string);
    
    procedure StartTimer;
    procedure SetTotalSamples(Samples: Int64);
    
    property OnProgress: TGPURenderProgressEvent read FOnProgress write FOnProgress;
    property OnStatus: TGPURenderStatusEvent read FOnStatus write FOnStatus;
    property OnComplete: TGPURenderCompleteEvent read FOnComplete write FOnComplete;
  end;

implementation

constructor TGPURenderingCallback.Create;
begin
  inherited Create;
  FOnProgress := nil;
  FOnStatus := nil;
  FOnComplete := nil;
  FStartTime := 0;
  FTotalSamples := 0;
end;

destructor TGPURenderingCallback.Destroy;
begin
  inherited Destroy;
end;

procedure TGPURenderingCallback.StartTimer;
begin
  FStartTime := Now;
end;

procedure TGPURenderingCallback.SetTotalSamples(Samples: Int64);
begin
  FTotalSamples := Samples;
end;

procedure TGPURenderingCallback.OnRenderProgress(ProgressPercent: Double; SamplesCompleted: Int64);
var
  ElapsedSeconds: Integer;
  RemainingSeconds: Integer;
begin
  if Assigned(FOnProgress) then
  begin
    ElapsedSeconds := SecondsBetween(FStartTime, Now);
    if (SamplesCompleted > 0) and (ElapsedSeconds > 0) then
      RemainingSeconds := Round((FTotalSamples - SamplesCompleted) * ElapsedSeconds / SamplesCompleted)
    else
      RemainingSeconds := 0;

    FOnProgress(Self, ProgressPercent, SamplesCompleted, RemainingSeconds);
  end;
end;

procedure TGPURenderingCallback.OnRenderStatus(const Message: string);
begin
  if Assigned(FOnStatus) then
    FOnStatus(Self, Message);
end;

procedure TGPURenderingCallback.OnRenderComplete(Success: Boolean; const ErrorMessage: string);
begin
  if Assigned(FOnComplete) then
    FOnComplete(Self, Success, ErrorMessage);
end;

end.
