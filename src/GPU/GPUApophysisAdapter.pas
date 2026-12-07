unit GPUApophysisAdapter;

{**
  Apophysis GPU Rendering Adapter
  Integrates GPU renderer with Apophysis pipeline (minimal Phase 5 stub)
*}

interface

uses
  Windows, SysUtils, Classes, Math, Graphics, Generics.Collections,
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
    FGPUDevice: TGPUDevice;
    FRenderingMode: TGPURenderingMode;
    FGPUAvailable: Boolean;
    FCurrentDeviceInfo: TGPUDeviceInfo;
    FProgressiveRenderer: TGPUProgressiveRenderer;
    FFallbackReason: string;
    FEnableQualityValidation: Boolean;
    FQualityThreshold: Double;

  public
    constructor Create;
    destructor Destroy; override;

    function GetAvailableGPUDevices: TArray<TGPUDeviceInfo>;
    function GetCurrentDeviceInfo: TGPUDeviceInfo;
    procedure SelectDevice(const DeviceID: Integer);
    procedure SetRenderingMode(const Mode: TGPURenderingMode);
    function IsGPUAvailable: Boolean;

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
  FGPUDevice := nil;
  FProgressiveRenderer := nil;
end;

destructor TGPUApophysisAdapter.Destroy;
begin
  FProgressiveRenderer := nil;
  FGPUDevice := nil;
  inherited Destroy;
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
  Result := FGPUAvailable;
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
  Result.WasGPURendered := False;
  Result.ErrorMessage := 'GPU rendering not yet implemented';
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
  { Stub }
end;

procedure TGPUApophysisAdapter.Resume;
begin
  { Stub }
end;

procedure TGPUApophysisAdapter.Stop;
begin
  { Stub }
end;

function TGPUApophysisAdapter.GetCurrentFrameAsBitmap(Width, Height: Integer): TBitmap;
begin
  Result := TBitmap.Create;
  Result.Width := Width;
  Result.Height := Height;
  Result.Canvas.Brush.Color := clBlack;
  Result.Canvas.FillRect(Rect(0, 0, Width, Height));
  { TODO Step 10: read histogram buffer, apply gamma/vibrancy tone mapping, draw pixels }
end;

end.
