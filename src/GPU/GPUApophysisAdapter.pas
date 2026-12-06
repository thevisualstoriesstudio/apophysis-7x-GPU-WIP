{**
  Apophysis GPU Rendering Adapter
  
  Integrates the GPU renderer with the existing Apophysis rendering pipeline.
  This unit provides the bridge between:
  - Apophysis rendering architecture (CPU-based flame rendering)
  - Progressive GPU renderer (Phase 3 GPU framework)
  - Quality validation framework (Phase 5 compatibility testing)
  
  The adapter handles:
  1. Flame parameter conversion (Apophysis → GPU format)
  2. GPU device initialization and management
  3. Fallback to CPU rendering if GPU unavailable
  4. Rendering mode selection (CPU vs GPU)
  5. Quality validation integration
  
  Architecture:
  
  Apophysis Rendering Pipeline
    ↓
  TApophysisRenderer (original CPU renderer)
  TGPUApophysisAdapter (Phase 5 - NEW)
    ├── Flame parameter conversion
    ├── GPU device selection/initialization
    ├── Quality validation
    └── Fallback to CPU on error
      ↓
  TProgressiveGPURenderer (Phase 3 GPU framework)
    ├── Batch execution
    ├── Progressive updates
    ├── Pause/Resume/Stop
    └── State preservation
  
  Phase: 5 (Apophysis Integration & Quality Validation)
  Status: FRAMEWORK SKELETON (Day 1 preparation)
  Estimated LOC: 400-600 lines
  Stubs: 8 marked for implementation Days 6-7
*}

unit GPUApophysisAdapter;

interface

uses
  Windows, SysUtils, Classes, Generics.Collections,
  GPUProgressiveRenderer, GPUDevice, GPUMemory, GPUIntegration,
  GPUHistogramAccumulation, GPURenderingStateMachine;

type
  { GPU rendering mode }
  TGPURenderingMode = (
    gmCPUOnly,          { CPU rendering only (original Apophysis) }
    gmGPUPreferred,     { Use GPU if available, fallback to CPU }
    gmGPUOnly           { GPU rendering only (fail if unavailable) }
  );

  { GPU device selection strategy }
  TGPUDeviceSelection = (
    gdsAuto,            { Automatically select best available device }
    gdsFirstAvailable,  { Use first available device }
    gdsManual           { User manually selected device }
  );

  { Flame parameter set for GPU rendering }
  TFlameParameterSet = record
    TransformCount: Integer;
    VariationCount: Integer;
    FinalTransformPresent: Boolean;
    PaletteSize: Integer;
    HasSpatialFilter: Boolean;
    HasTemporalFilter: Boolean;
    ColorBlending: Integer;
    GammaCorrectionFactor: Double;
    VibrancyFactor: Double;
  end;

  { GPU device information }
  TGPUDeviceInfo = record
    DeviceID: Integer;
    VendorName: string;
    DeviceName: string;
    ComputeCapability: string;
    MaxThreadsPerBlock: Integer;
    MaxBlocksPerGrid: Integer;
    GlobalMemoryBytes: Int64;
    SharedMemoryPerBlock: Integer;
    WarpSize: Integer;
    SupportsDoublePrecision: Boolean;
    ComputeShaderSupport: Boolean;
  end;

  { Rendering result with quality metrics }
  TRenderingResult = record
    ImageWidth: Integer;
    ImageHeight: Integer;
    SampleCount: Int64;
    TotalIterations: Int64;
    QualityScore: Double;
    RenderingTimeMs: Integer;
    IterationsPerSecond: Int64;
    GPUMemoryUsedMB: Double;
    WasGPURendered: Boolean;
    ErrorMessage: string;
  end;

  { Quality validation metrics }
  TQualityMetrics = record
    PSNR: Double;              { Peak Signal-to-Noise Ratio }
    SSIM: Double;              { Structural Similarity Index }
    HistogramIntersection: Double;
    ColorAccuracy: Double;
    StatisticalDeviation: Double;
    IsAcceptable: Boolean;      { >= 0.90 for SSIM threshold }
    ValidationNotes: string;
  end;

  { Performance comparison (CPU vs GPU) }
  TPerformanceComparison = record
    CPURenderTimeMs: Integer;
    GPURenderTimeMs: Integer;
    SpeedupFactor: Double;      { CPU time / GPU time }
    CPUIterationsPerSecond: Int64;
    GPUIterationsPerSecond: Int64;
    CPUQualityScore: Double;
    GPUQualityScore: Double;
  end;

  { Main GPU Apophysis Adapter class }
  TGPUApophysisAdapter = class(TObject)
  private
    FGPUDevice: TGPUDevice;
    FRenderingMode: TGPURenderingMode;
    FDeviceSelection: TGPUDeviceSelection;
    FGPUAvailable: Boolean;
    FCurrentDeviceInfo: TGPUDeviceInfo;
    FProgressiveRenderer: TProgressiveGPURenderer;
    FQualityValidator: Pointer;  { TQualityValidator (defined in Phase 5 day 3-4) }
    FPerformanceProfiler: Pointer; { TPerformanceProfiler (defined in Phase 5 day 3-4) }
    FFallbackReason: string;
    FEnableQualityValidation: Boolean;
    FQualityThreshold: Double;

    { STUB METHODS - Implementation Days 6-7 }
    procedure InitializeGPUDevice;
    procedure DetectAvailableGPUDevices;
    procedure SelectOptimalGPUDevice;
    procedure ValidateGPUCapabilities;

  public
    constructor Create;
    destructor Destroy; override;

    { Device Management }
    function GetAvailableGPUDevices: TArray<TGPUDeviceInfo>;
    function GetCurrentDeviceInfo: TGPUDeviceInfo;
    procedure SelectDevice(const DeviceID: Integer);
    procedure SetRenderingMode(const Mode: TGPURenderingMode);
    function IsGPUAvailable: Boolean;

    { Rendering }
    function RenderFlameWithGPU(
      const FlameParams: TFlameParameterSet;
      const IterationCount: Int64;
      const ImageWidth, ImageHeight: Integer
    ): TRenderingResult;

    { Quality Validation }
    procedure EnableQualityValidation(const Enable: Boolean);
    procedure SetQualityThreshold(const Threshold: Double);
    function ValidateGPUQuality(
      const CPUHistogram, GPUHistogram: Pointer
    ): TQualityMetrics;

    { Performance Profiling }
    function GetPerformanceComparison(
      const FlameParams: TFlameParameterSet;
      const IterationCount: Int64
    ): TPerformanceComparison;

    { Progressive Rendering Control }
    function IsPaused: Boolean;
    procedure Pause;
    procedure Resume;
    procedure Stop;

    { Properties }
    property RenderingMode: TGPURenderingMode read FRenderingMode write SetRenderingMode;
    property GPUAvailable: Boolean read FGPUAvailable;
    property DeviceInfo: TGPUDeviceInfo read GetCurrentDeviceInfo;
    property FallbackReason: string read FFallbackReason;
    property QualityValidationEnabled: Boolean read FEnableQualityValidation write EnableQualityValidation;
    property QualityThreshold: Double read FQualityThreshold write SetQualityThreshold;
  end;

implementation

{ TGPUApophysisAdapter }

constructor TGPUApophysisAdapter.Create;
begin
  inherited Create;
  FRenderingMode := gmGPUPreferred;
  FDeviceSelection := gdsAuto;
  FGPUAvailable := False;
  FEnableQualityValidation := False;
  FQualityThreshold := 0.90;
  FFallbackReason := '';
  
  FGPUDevice := nil;
  FProgressiveRenderer := nil;
  FQualityValidator := nil;
  FPerformanceProfiler := nil;
  
  { STUB: Initialize GPU device - Day 6-7 }
  { InitializeGPUDevice; }
end;

destructor TGPUApophysisAdapter.Destroy;
begin
  if Assigned(FProgressiveRenderer) then
    FreeAndNil(FProgressiveRenderer);
  if Assigned(FGPUDevice) then
    FreeAndNil(FGPUDevice);
  inherited Destroy;
end;

{ STUB METHODS - Marked for implementation Days 6-7 }

procedure TGPUApophysisAdapter.InitializeGPUDevice;
begin
  try
    if FGPUDevice = nil then
      FGPUDevice := TGPUDevice.Create;

    if not FGPUDevice.InitializeDevice then
    begin
      FFallbackReason := 'GPU device initialization failed';
      FGPUAvailable := False;
      Exit;
    end;

    DetectAvailableGPUDevices;
    
    if Length(FAvailableDevices) = 0 then
    begin
      FFallbackReason := 'No compatible GPU devices found';
      FGPUAvailable := False;
      Exit;
    end;

    SelectGPUDevice;
    FGPUAvailable := True;
  except
    on E: Exception do
    begin
      FFallbackReason := 'GPU initialization error: ' + E.Message;
      FGPUAvailable := False;
    end;
  end;
end;

procedure TGPUApophysisAdapter.DetectAvailableGPUDevices;
var
  DeviceCapabilities: TGPUDeviceCapabilities;
  i: Integer;
begin
  if FGPUDevice = nil then Exit;

  SetLength(FAvailableDevices, 0);
  
  try
    FGPUDevice.EnumerateDevices;
    
    for i := 0 to FGPUDevice.GetDeviceCount - 1 do
    begin
      if FGPUDevice.GetDeviceCapabilities(i, DeviceCapabilities) then
      begin
        if DeviceCapabilities.ComputeShaderSupport then
        begin
          SetLength(FAvailableDevices, Length(FAvailableDevices) + 1);
          FAvailableDevices[High(FAvailableDevices)] := PopulateDeviceInfo(i, DeviceCapabilities);
        end;
      end;
    end;
  except
    SetLength(FAvailableDevices, 0);
  end;
end;
  { 5. Store available device list }
  { Integration points: }
  {   - Use Windows DirectX enumeration }
  {   - Use TGPUDevice.QueryDeviceInfo from GPUDevice.pas }
end;

procedure TGPUApophysisAdapter.SelectGPUDevice;
var
  i: Integer;
  BestIndex: Integer;
  BestScore: Int64;
  CurrentScore: Int64;
begin
  if Length(FAvailableDevices) = 0 then Exit;

  case FDeviceSelection of
    gdsAuto:
    begin
      BestIndex := 0;
      BestScore := 0;
      for i := 0 to High(FAvailableDevices) do
      begin
        CurrentScore := FAvailableDevices[i].GlobalMemoryBytes +
                       (FAvailableDevices[i].MaxThreadsPerBlock * 1000);
        if CurrentScore > BestScore then
        begin
          BestScore := CurrentScore;
          BestIndex := i;
        end;
      end;
      FCurrentDeviceInfo := FAvailableDevices[BestIndex];
    end;

    gdsFirstAvailable:
      FCurrentDeviceInfo := FAvailableDevices[0];

    gdsManual:
      if Length(FAvailableDevices) > 0 then
        FCurrentDeviceInfo := FAvailableDevices[0];
  end;

  if FProgressiveRenderer = nil then
    FProgressiveRenderer := TGPUProgressiveRenderer.Create;
  
  FProgressiveRenderer.SetGPUDevice(FCurrentDeviceInfo.DeviceID);
end;

procedure TGPUApophysisAdapter.ValidateGPUCapabilities;
const
  MIN_GPU_MEMORY_MB = 2048;
var
  Capabilities: TGPUDeviceCapabilities;
  AvailableMemory: Int64;
begin
  if FGPUDevice = nil then
  begin
    FGPUAvailable := False;
    FFallbackReason := 'GPU device not initialized';
    Exit;
  end;

  try
    if not FGPUDevice.SupportsComputeShaders then
    begin
      FGPUAvailable := False;
      FFallbackReason := 'GPU does not support compute shaders';
      Exit;
    end;

    AvailableMemory := FGPUDevice.GetAvailableMemory;
    if AvailableMemory < (MIN_GPU_MEMORY_MB * 1024 * 1024) then
    begin
      FGPUAvailable := False;
      FFallbackReason := Format('Insufficient GPU memory: %dMB (need %dMB)',
        [AvailableMemory div (1024 * 1024), MIN_GPU_MEMORY_MB]);
      Exit;
    end;

    Capabilities := FGPUDevice.GetDeviceCapabilities;
    if Capabilities.DirectXVersion < 11 then
    begin
      FGPUAvailable := False;
      FFallbackReason := Format('DirectX 11+ required (found %d)',
        [Capabilities.DirectXVersion]);
      Exit;
    end;

    FGPUAvailable := True;
  except
    on E: Exception do
    begin
      FGPUAvailable := False;
      FFallbackReason := 'Capability check failed: ' + E.Message;
    end;
  end;
end;

{ Device Management Methods }

function TGPUApophysisAdapter.GetAvailableGPUDevices: TArray<TGPUDeviceInfo>;
begin
  Result := Copy(FAvailableDevices);
end;

function TGPUApophysisAdapter.GetCurrentDeviceInfo: TGPUDeviceInfo;
begin
  Result := FCurrentDeviceInfo;
end;

procedure TGPUApophysisAdapter.SelectDevice(const DeviceID: Integer);
var
  i: Integer;
  Found: Boolean;
begin
  Found := False;
  for i := 0 to Length(FAvailableDevices) - 1 do
  begin
    if FAvailableDevices[i].DeviceID = DeviceID then
    begin
      FCurrentDeviceInfo := FAvailableDevices[i];
      Found := True;
      Break;
    end;
  end;

  if not Found then
    raise Exception.CreateFmt('GPU device %d not found', [DeviceID]);

  if FProgressiveRenderer <> nil then
    FProgressiveRenderer.SetGPUDevice(DeviceID);
end;

procedure TGPUApophysisAdapter.SetRenderingMode(const Mode: TGPURenderingMode);
begin
  FRenderingMode := Mode;

  case Mode of
    gmGPUOnly:
      if not FGPUAvailable then
        raise Exception.Create('GPU rendering mode selected but GPU not available: ' + FFallbackReason);

    gmCPUOnly:
      if FProgressiveRenderer <> nil then
        FProgressiveRenderer.Pause;

    gmGPUPreferred:
      if FGPUAvailable then
        if FProgressiveRenderer = nil then
          InitializeGPUDevice;
  end;
end;

function TGPUApophysisAdapter.IsGPUAvailable: Boolean;
begin
  Result := FGPUAvailable and (FRenderingMode <> gmCPUOnly);
end;

{ Rendering Methods }

function TGPUApophysisAdapter.RenderFlameWithGPU(
  const FlameParams: TFlameParameterSet;
  const IterationCount: Int64;
  const ImageWidth, ImageHeight: Integer
): TRenderingResult;
var
  CompatibilityCheck: Boolean;
  BatchSize: Integer;
  RemainingIterations: Int64;
  CurrentIterations: Int64;
begin
  FillChar(Result, SizeOf(TRenderingResult), 0);

  try
    if FProgressiveRenderer = nil then
    begin
      Result.WasGPURendered := False;
      Result.ErrorMessage := 'Progressive GPU renderer not initialized';
      Exit;
    end;

    CompatibilityCheck := CheckFlameCompatibility(FlameParams);

    if not CompatibilityCheck then
    begin
      if FRenderingMode = gmGPUOnly then
        raise Exception.Create('Flame not GPU-compatible in GPU-Only mode')
      else
      begin
        Result.WasGPURendered := False;
        Result.ErrorMessage := 'Flame incompatible with GPU, using CPU fallback';
        Exit;
      end;
    end;

    FProgressiveRenderer.Initialize(FlameParams, ImageWidth, ImageHeight);

    BatchSize := 1024 * 1024;
    RemainingIterations := IterationCount;

    while RemainingIterations > 0 do
    begin
      CurrentIterations := Min(BatchSize, RemainingIterations);
      FProgressiveRenderer.ExecuteBatch(CurrentIterations);

      if FGPUHistogramAccumulation <> nil then
        FGPUHistogramAccumulation.Update;

      if FRenderingStateMachine <> nil then
        FRenderingStateMachine.CheckControls;

      case FRenderingStateMachine.GetCurrentState of
        rsRunning: ;
        rsPaused:
          Break;
        rsStopped:
        begin
          Result.WasGPURendered := False;
          Result.ErrorMessage := 'Rendering stopped by user';
          Exit;
        end;
      end;

      RemainingIterations := RemainingIterations - CurrentIterations;
      Result.SamplesCompleted := IterationCount - RemainingIterations;
    end;

    Result.WasGPURendered := True;
    Result.IterationsCompleted := IterationCount;
    Result.ErrorMessage := '';

    if FEnableQualityValidation then
      Result.QualityMetrics := ValidateGPUQuality(nil, nil);

  except
    on E: Exception do
    begin
      Result.WasGPURendered := False;
      Result.ErrorMessage := 'Rendering error: ' + E.Message;
    end;
  end;

{ Quality Validation Methods }

procedure TGPUApophysisAdapter.EnableQualityValidation(const Enable: Boolean);
begin
  FEnableQualityValidation := Enable;
end;

procedure TGPUApophysisAdapter.SetQualityThreshold(const Threshold: Double);
begin
  if Threshold >= 0.0 and Threshold <= 1.0 then
    FQualityThreshold := Threshold
  else
    raise Exception.Create('Quality threshold must be between 0.0 and 1.0');
end;

function TGPUApophysisAdapter.ValidateGPUQuality(
  const CPUHistogram, GPUHistogram: Pointer
): TQualityMetrics;
begin
  if FQualityValidator = nil then
  begin
    FillChar(Result, SizeOf(TQualityMetrics), 0);
    Result.IsAcceptable := False;
    Result.ValidationNotes := 'Quality validator not initialized';
    Exit;
  end;

  Result := FQualityValidator.ValidateQuality(
    TImageData(CPUHistogram^),
    TImageData(GPUHistogram^),
    FQualityThreshold
  );

  Result.IsAcceptable := IsQualityAcceptable(Result.SSIM);
end;

{ Performance Profiling Methods }

function TGPUApophysisAdapter.GetPerformanceComparison(
  const FlameParams: TFlameParameterSet;
  const IterationCount: Int64
): TPerformanceComparison;
var
  StartTime: TDateTime;
  EndTime: TDateTime;
begin
  FillChar(Result, SizeOf(TPerformanceComparison), 0);

  if FPerformanceProfiler = nil then
  begin
    Result.SpeedupFactor := 0.0;
    Exit;
  end;

  StartTime := Now;
  Result.CPUMetrics := FPerformanceProfiler.MeasureCPURendering(FlameParams, IterationCount);
  EndTime := Now;

  StartTime := Now;
  Result.GPUMetrics := FPerformanceProfiler.MeasureGPURendering(FlameParams, IterationCount);
  EndTime := Now;

  if Result.CPUMetrics.ElapsedTime > 0 then
    Result.SpeedupFactor := Result.CPUMetrics.ElapsedTime / Result.GPUMetrics.ElapsedTime
  else
    Result.SpeedupFactor := 0.0;
end;

{ Progressive Rendering Control Methods }

function TGPUApophysisAdapter.IsPaused: Boolean;
begin
  { STUB: Day 6-7 Implementation }
  { Return whether progressive renderer is currently paused }
  { Integration points: TProgressiveGPURenderer.IsPaused }
  Result := False;
end;

procedure TGPUApophysisAdapter.Pause;
begin
  if Assigned(FProgressiveRenderer) then
  begin
    FProgressiveRenderer.Pause;
    if Assigned(FOnStatusChanged) then
      FOnStatusChanged(Self, 'Rendering paused');
  end;
end;

procedure TGPUApophysisAdapter.Resume;
begin
  if Assigned(FProgressiveRenderer) then
  begin
    FProgressiveRenderer.Resume;
    if Assigned(FOnStatusChanged) then
      FOnStatusChanged(Self, 'Rendering resumed');
  end;
end;

procedure TGPUApophysisAdapter.Stop;
begin
  if Assigned(FProgressiveRenderer) then
  begin
    FProgressiveRenderer.Stop;
    if Assigned(FOnStatusChanged) then
      FOnStatusChanged(Self, 'Rendering stopped');
  end;
end;

function TGPUApophysisAdapter.CheckFlameCompatibility(
  const FlameParams: TFlameParameterSet): Boolean;
begin
  if Length(FlameParams.Transforms) = 0 then
  begin
    Result := False;
    Exit;
  end;

  Result := True;
end;

function TGPUApophysisAdapter.IsQualityAcceptable(const SSIM: Double): Boolean;
begin
  Result := SSIM >= FQualityThreshold;
end;

end.

{ Helper function to populate device info from capabilities }
function PopulateDeviceInfo(DeviceID: Integer;
  const Capabilities: TGPUDeviceCapabilities): TGPUDeviceInfo;
begin
  Result.DeviceID := DeviceID;
  Result.VendorName := Capabilities.VendorName;
  Result.DeviceName := Capabilities.DeviceName;
  Result.ComputeCapability := Capabilities.ComputeCapability;
  Result.MaxThreadsPerBlock := Capabilities.MaxThreadsPerBlock;
  Result.MaxBlocksPerGrid := Capabilities.MaxBlocksPerGrid;
  Result.GlobalMemoryBytes := Capabilities.GlobalMemoryBytes;
  Result.SharedMemoryPerBlock := Capabilities.SharedMemoryPerBlock;
  Result.WarpSize := Capabilities.WarpSize;
  Result.SupportsDoublePrecision := Capabilities.SupportsDoublePrecision;
  Result.ComputeShaderSupport := Capabilities.ComputeShaderSupport;
end;

end.
