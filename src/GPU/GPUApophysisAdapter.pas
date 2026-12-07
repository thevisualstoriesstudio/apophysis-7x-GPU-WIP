unit GPUApophysisAdapter;

{**
  Apophysis GPU Rendering Adapter
  Wires TD3D11FlameRenderer into the Apophysis rendering pipeline.
*}

interface

uses
  Windows, SysUtils, Classes, Math, Graphics, Generics.Collections,
  ControlPoint,
  D3D11FlameRenderer,
  GPUProgressiveRenderer, GPUDevice, GPUMemory, GPUIntegration,
  GPUHistogramAccumulation, GPURenderingStateMachine;

type
  TGPURenderingMode = (gmCPUOnly, gmGPUPreferred, gmGPUOnly);
  TGPUDeviceSelection = (gdsAuto, gdsFirstAvailable, gdsManual);

  TFlameParameterSet = record
    TransformCount: Integer;
    VariationCount: Integer;
    FinalTransformPresent: Boolean;
    PaletteSize: Integer;
  end;

  TGPUDeviceInfo = record
    DeviceID: Integer;
    VendorName: string;
    DeviceName: string;
    ComputeCapability: string;
    MaxThreadsPerBlock: Integer;
    GlobalMemoryBytes: Int64;
  end;

  TRenderingResult = record
    ImageWidth: Integer;
    ImageHeight: Integer;
    SampleCount: Int64;
    QualityScore: Double;
    WasGPURendered: Boolean;
    ErrorMessage: string;
  end;

  TQualityMetrics = record
    PSNR: Double;
    SSIM: Double;
    IsAcceptable: Boolean;
  end;

  TPerformanceComparison = record
    CPURenderTimeMs: Integer;
    GPURenderTimeMs: Integer;
  end;

  TGPUApophysisAdapter = class(TObject)
  private
    FFlameRenderer: TD3D11FlameRenderer;
    FRenderingMode: TGPURenderingMode;
    FGPUAvailable: Boolean;
    FCurrentDeviceInfo: TGPUDeviceInfo;
    FFallbackReason: string;
    FEnableQualityValidation: Boolean;
    FQualityThreshold: Double;
    FLastCP: TControlPoint;
    FLastWidth, FLastHeight: Integer;
    FStopped: Boolean;

  public
    constructor Create;
    destructor Destroy; override;

    { Called by GPUIntegrationHook.Initialize — tries to create D3D11 device }
    function InitializeGPU: Boolean;

    function GetAvailableGPUDevices: TArray<TGPUDeviceInfo>;
    function GetCurrentDeviceInfo: TGPUDeviceInfo;
    procedure SelectDevice(const DeviceID: Integer);
    procedure SetRenderingMode(const Mode: TGPURenderingMode);
    function IsGPUAvailable: Boolean;

    { Start GPU render for a given ControlPoint }
    function StartGPURender(const CP: TControlPoint; Width, Height: Integer): Boolean;
    { Dispatch one more batch (called by timer) }
    procedure DispatchBatch;

    function RenderFlameWithGPU(
      const FlameParams: TFlameParameterSet;
      const IterationCount: Int64;
      const ImageWidth, ImageHeight: Integer
    ): TRenderingResult;

    procedure EnableQualityValidation(const Enable: Boolean);
    procedure SetQualityThreshold(const Threshold: Double);
    function ValidateGPUQuality(
      const CPUHistogram, GPUHistogram: Pointer
    ): TQualityMetrics;

    function GetPerformanceComparison(
      const FlameParams: TFlameParameterSet;
      const IterationCount: Int64
    ): TPerformanceComparison;

    function IsPaused: Boolean;
    procedure Pause;
    procedure Resume;
    procedure Stop;

    function GetCurrentFrameAsBitmap(Width, Height: Integer): TBitmap;

    property RenderingMode: TGPURenderingMode read FRenderingMode write SetRenderingMode;
    property GPUAvailable: Boolean read FGPUAvailable;
    property DeviceInfo: TGPUDeviceInfo read GetCurrentDeviceInfo;
    property FallbackReason: string read FFallbackReason;
    property QualityValidationEnabled: Boolean read FEnableQualityValidation write EnableQualityValidation;
    property QualityThreshold: Double read FQualityThreshold write SetQualityThreshold;
  end;

implementation

constructor TGPUApophysisAdapter.Create;
begin
  inherited Create;
  FRenderingMode := gmGPUPreferred;
  FGPUAvailable := False;
  FEnableQualityValidation := False;
  FQualityThreshold := 0.90;
  FFallbackReason := '';
  FFlameRenderer := nil;
  FLastCP := nil;
  FLastWidth := 0;
  FLastHeight := 0;
  FStopped := True;
end;

destructor TGPUApophysisAdapter.Destroy;
begin
  FStopped := True;
  if Assigned(FFlameRenderer) then
    FFlameRenderer.Stop;
  FreeAndNil(FFlameRenderer);
  inherited Destroy;
end;

function TGPUApophysisAdapter.InitializeGPU: Boolean;
begin
  Result := False;
  try
    if FFlameRenderer = nil then
      FFlameRenderer := TD3D11FlameRenderer.Create;
    if FFlameRenderer.Initialize then
    begin
      FGPUAvailable := True;
      FFallbackReason := '';
      Result := True;
    end else
    begin
      FGPUAvailable := False;
      FFallbackReason := FFlameRenderer.LastError;
      if FFallbackReason = '' then
        FFallbackReason := 'D3D11 init failed (driver/device/shader setup)';
    end;
  except
    on E: Exception do
    begin
      FGPUAvailable := False;
      FFallbackReason := 'GPU init exception: ' + E.Message;
    end;
  end;
end;

function TGPUApophysisAdapter.GetAvailableGPUDevices: TArray<TGPUDeviceInfo>;
begin
  SetLength(Result, 0);
end;

function TGPUApophysisAdapter.GetCurrentDeviceInfo: TGPUDeviceInfo;
begin
  Result := FCurrentDeviceInfo;
end;

procedure TGPUApophysisAdapter.SelectDevice(const DeviceID: Integer);
begin
  FCurrentDeviceInfo.DeviceID := DeviceID;
end;

procedure TGPUApophysisAdapter.SetRenderingMode(const Mode: TGPURenderingMode);
begin
  FRenderingMode := Mode;
end;

function TGPUApophysisAdapter.IsGPUAvailable: Boolean;
begin
  Result := FGPUAvailable and Assigned(FFlameRenderer) and FFlameRenderer.IsAvailable;
end;

function TGPUApophysisAdapter.StartGPURender(const CP: TControlPoint; Width, Height: Integer): Boolean;
begin
  Result := False;
  if not IsGPUAvailable then
  begin
    if FFallbackReason = '' then
      FFallbackReason := 'GPU device is unavailable';
    Exit;
  end;
  FLastCP := CP;
  FLastWidth := Width;
  FLastHeight := Height;
  if not FFlameRenderer.LoadFlameParams(CP, Width, Height) then
  begin
    FFallbackReason := FFlameRenderer.LastError;
    if FFallbackReason = '' then
      FFallbackReason := 'GPU parameter/buffer setup failed';
    Exit;
  end;
  FStopped := False;
  FFlameRenderer.ResetHistogram;
  FFlameRenderer.DispatchBatch;
  Result := True;
end;

procedure TGPUApophysisAdapter.DispatchBatch;
begin
  if IsGPUAvailable and (not FStopped) then
    FFlameRenderer.DispatchBatch;
end;

function TGPUApophysisAdapter.RenderFlameWithGPU(
  const FlameParams: TFlameParameterSet;
  const IterationCount: Int64;
  const ImageWidth, ImageHeight: Integer
): TRenderingResult;
begin
  Result.ImageWidth := ImageWidth;
  Result.ImageHeight := ImageHeight;
  Result.SampleCount := 0;
  Result.QualityScore := 0;
  Result.WasGPURendered := FGPUAvailable;
  Result.ErrorMessage := '';
end;

procedure TGPUApophysisAdapter.EnableQualityValidation(const Enable: Boolean);
begin
  FEnableQualityValidation := Enable;
end;

procedure TGPUApophysisAdapter.SetQualityThreshold(const Threshold: Double);
begin
  FQualityThreshold := Threshold;
end;

function TGPUApophysisAdapter.ValidateGPUQuality(
  const CPUHistogram, GPUHistogram: Pointer
): TQualityMetrics;
begin
  Result.PSNR := 0;
  Result.SSIM := 0;
  Result.IsAcceptable := False;
end;

function TGPUApophysisAdapter.GetPerformanceComparison(
  const FlameParams: TFlameParameterSet;
  const IterationCount: Int64
): TPerformanceComparison;
begin
  Result.CPURenderTimeMs := 0;
  Result.GPURenderTimeMs := 0;
end;

function TGPUApophysisAdapter.IsPaused: Boolean;
begin
  Result := False;
end;

procedure TGPUApophysisAdapter.Pause;
begin
  FStopped := True;
end;

procedure TGPUApophysisAdapter.Resume;
begin
  if IsGPUAvailable then
    FStopped := False;
end;

procedure TGPUApophysisAdapter.Stop;
begin
  FStopped := True;
  if Assigned(FFlameRenderer) then
    FFlameRenderer.Stop;
end;

function TGPUApophysisAdapter.GetCurrentFrameAsBitmap(Width, Height: Integer): TBitmap;
begin
  if IsGPUAvailable and Assigned(FFlameRenderer) then
  begin
    if not FStopped then
      FFlameRenderer.DispatchBatch;
    Result := FFlameRenderer.GetCurrentBitmap(Width, Height);
  end else
  begin
    Result := TBitmap.Create;
    Result.Width := Width;
    Result.Height := Height;
    Result.Canvas.Brush.Color := clBlack;
    Result.Canvas.FillRect(Rect(0, 0, Width, Height));
  end;
end;

end.
