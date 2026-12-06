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
  { STUB: Day 6-7 Implementation }
  { 1. Create GPU device instance }
  { 2. Detect available GPU hardware }
  { 3. Select optimal device based on FDeviceSelection }
  { 4. Validate GPU capabilities }
  { 5. Store device info in FCurrentDeviceInfo }
  { 6. Set FGPUAvailable := True }
  { Integration points: }
  {   - Use TGPUDevice.InitializeDevice from GPUDevice.pas }
  {   - Use TGPUDeviceCapabilities from GPUDevice.pas }
  {   - Catch exceptions and store in FFallbackReason }
end;

procedure TGPUApophysisAdapter.DetectAvailableGPUDevices;
begin
  { STUB: Day 6-7 Implementation }
  { 1. Query system for all available DirectX 11 devices }
  { 2. Filter for compute shader support }
  { 3. Query device capabilities (memory, compute units, etc.) }
  { 4. Build TGPUDeviceInfo array }
  { 5. Store available device list }
  { Integration points: }
  {   - Use Windows DirectX enumeration }
  {   - Use TGPUDevice.QueryDeviceInfo from GPUDevice.pas }
end;

procedure TGPUApophysisAdapter.SelectOptimalGPUDevice;
begin
  { STUB: Day 6-7 Implementation }
  { 1. Based on FDeviceSelection strategy: }
  {    - gdsAuto: Select device with most memory/compute units }
  {    - gdsFirstAvailable: Use first detected device }
  {    - gdsManual: (Already selected by user) }
  { 2. Update FCurrentDeviceInfo }
  { 3. Reinitialize progressive renderer with selected device }
  { Integration points: }
  {   - Enumerate available devices }
  {   - Compare device capabilities }
  {   - Create TProgressiveGPURenderer with selected device }
end;

procedure TGPUApophysisAdapter.ValidateGPUCapabilities;
begin
  { STUB: Day 6-7 Implementation }
  { 1. Check for DirectX 11 compute shader support }
  { 2. Verify minimum memory (2GB required) }
  { 3. Check for required shader capabilities }
  { 4. Validate that GPU device matches HLSL requirements }
  { 5. Set FGPUAvailable based on validation result }
  { 6. Store failure reason in FFallbackReason if validation fails }
  { Integration points: }
  {   - Use TGPUDevice.SupportsComputeShaders from GPUDevice.pas }
  {   - Use TGPUDevice.GetAvailableMemory from GPUDevice.pas }
  {   - Use TGPUDevice.GetDeviceCapabilities from GPUDevice.pas }
end;

{ Device Management Methods }

function TGPUApophysisAdapter.GetAvailableGPUDevices: TArray<TGPUDeviceInfo>;
begin
  { STUB: Day 6-7 Implementation }
  { Return array of detected GPU devices }
  { Integration points: DetectAvailableGPUDevices }
  SetLength(Result, 0);  { Placeholder }
end;

function TGPUApophysisAdapter.GetCurrentDeviceInfo: TGPUDeviceInfo;
begin
  Result := FCurrentDeviceInfo;
end;

procedure TGPUApophysisAdapter.SelectDevice(const DeviceID: Integer);
begin
  { STUB: Day 6-7 Implementation }
  { 1. Validate DeviceID exists in available devices }
  { 2. Update FCurrentDeviceInfo with selected device }
  { 3. Reinitialize progressive renderer }
  { 4. Trigger SelectOptimalGPUDevice if necessary }
end;

procedure TGPUApophysisAdapter.SetRenderingMode(const Mode: TGPURenderingMode);
begin
  FRenderingMode := Mode;
  { STUB: Day 6-7 Implementation }
  { 1. If mode = gmGPUOnly and not FGPUAvailable, raise exception }
  { 2. If mode = gmCPUOnly, disable GPU renderer }
  { 3. If mode = gmGPUPreferred, ensure GPU initialized }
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
begin
  { STUB: Day 6-7 Implementation }
  { 1. Validate flame parameters convertible to GPU format }
  { 2. If not GPU-compatible:
       - If gmGPUOnly: raise exception
       - If gmGPUPreferred: fallback to CPU (set WasGPURendered := False)
  { 3. Initialize progressive renderer with flame params }
  { 4. Execute batch rendering loop }
  { 5. Update histogram accumulation }
  { 6. Generate preview image }
  { 7. Check rendering controls (Pause/Resume/Stop) }
  { 8. Continue until iteration budget reached }
  { 9. Collect quality metrics if validation enabled }
  { 10. Measure performance metrics }
  { Integration points: }
  {   - Use TProgressiveGPURenderer.ExecuteBatch }
  {   - Use TGPUHistogramAccumulation.Update }
  {   - Use TRenderingStateMachine.CheckControls }
  {   - Use TQualityValidator.ValidateQuality (Phase 5 day 3-4) }
  FillChar(Result, SizeOf(TRenderingResult), 0);
  Result.WasGPURendered := False;
  Result.ErrorMessage := 'NOT IMPLEMENTED - Stub for Day 6-7';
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
  { STUB: Day 6-7 Implementation }
  { 1. Compare CPU and GPU histograms }
  { 2. Calculate PSNR, SSIM, histogram intersection }
  { 3. Measure color accuracy }
  { 4. Calculate statistical deviation }
  { 5. Determine IsAcceptable based on FQualityThreshold }
  { 6. Add validation notes }
  { Integration points: }
  {   - Use THistogramComparator for histogram analysis (Phase 5 day 3-4) }
  {   - Use TQualityValidator for metric calculation (Phase 5 day 3-4) }
  FillChar(Result, SizeOf(TQualityMetrics), 0);
  Result.IsAcceptable := False;
  Result.ValidationNotes := 'NOT IMPLEMENTED - Stub for Day 6-7';
end;

{ Performance Profiling Methods }

function TGPUApophysisAdapter.GetPerformanceComparison(
  const FlameParams: TFlameParameterSet;
  const IterationCount: Int64
): TPerformanceComparison;
begin
  { STUB: Day 6-7 Implementation }
  { 1. Render flame with CPU, measure time and iterations }
  { 2. Render flame with GPU, measure time and iterations }
  { 3. Calculate speedup factor }
  { 4. Compare quality scores at equal sample counts }
  { Integration points: }
  {   - Use TPerformanceProfiler.MeasureCPURendering (Phase 5 day 3-4) }
  {   - Use TPerformanceProfiler.MeasureGPURendering (Phase 5 day 3-4) }
  FillChar(Result, SizeOf(TPerformanceComparison), 0);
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
  { STUB: Day 6-7 Implementation }
  { 1. Call TProgressiveGPURenderer.Pause }
  { 2. Preserve accumulated state }
  { Integration points: TProgressiveGPURenderer.Pause }
end;

procedure TGPUApophysisAdapter.Resume;
begin
  { STUB: Day 6-7 Implementation }
  { 1. Call TProgressiveGPURenderer.Resume }
  { 2. Continue from accumulated state }
  { Integration points: TProgressiveGPURenderer.Resume }
end;

procedure TGPUApophysisAdapter.Stop;
begin
  { STUB: Day 6-7 Implementation }
  { 1. Call TProgressiveGPURenderer.Stop }
  { 2. Release GPU resources safely }
  { 3. Keep partial image available }
  { Integration points: TProgressiveGPURenderer.Stop }
end;

end.
