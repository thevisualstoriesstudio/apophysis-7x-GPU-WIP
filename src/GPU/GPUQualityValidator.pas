{**
  Quality Validation Framework for GPU Rendering
  
  Implements histogram comparison and quality metrics for validating
  that GPU-rendered images meet quality standards compared to CPU rendering.
  
  This unit provides:
  1. Histogram comparison (CPU vs GPU)
  2. Quality metric calculation (PSNR, SSIM, histogram intersection)
  3. Statistical deviation measurement
  4. Quality acceptance testing
  5. Regression test automation
  
  Phase: 5 (Apophysis Integration & Quality Validation)
  Status: FRAMEWORK SKELETON (Day 3-4 preparation)
  Estimated LOC: 500-700 lines
  Stubs: 10+ marked for implementation Days 8-9
  
  Quality Metrics Definition:
  - PSNR >= 20 dB: Acceptable quality (industry standard)
  - SSIM >= 0.90: Good perceptual similarity (target for Phase 5)
  - Histogram Intersection >= 0.85: Color distribution match
  - Statistical Deviation <= 5%: Numerical accuracy
*}

unit GPUQualityValidator;

interface

uses
  Windows, SysUtils, Classes, Math, StrUtils,
  Generics.Collections, Generics.Defaults;

type
  { Histogram data (256 bins for grayscale or luminance) }
  THistogramData = array[0..255] of Int64;
  PHistogramData = ^THistogramData;

  { Image data for quality comparison }
  TImageData = record
    Width: Integer;
    Height: Integer;
    PixelData: array of LongWord;  { RGBA32 format }
  end;

  { Detailed quality metrics }
  TQualityMetrics = record
    PSNR: Double;                  { Peak Signal-to-Noise Ratio (dB) }
    SSIM: Double;                  { Structural Similarity Index (0-1) }
    HistogramIntersection: Double;  { Histogram overlap (0-1) }
    ColorAccuracy: Double;         { RGB accuracy (0-1) }
    AlphaAccuracy: Double;         { Alpha channel accuracy (0-1) }
    StatisticalDeviation: Double;  { L2 norm deviation (%) }
    MaxPixelError: Double;         { Maximum per-pixel error }
    MeanSquaredError: Double;      { MSE metric }
    IsAcceptableQuality: Boolean;  { Passes quality threshold }
    QualityGrade: string;          { 'EXCELLENT', 'GOOD', 'ACCEPTABLE', 'POOR' }
    ValidationNotes: string;       { Detailed validation results }
  end;

  { Histogram comparison results }
  THistogramComparison = record
    CPUHistogram: THistogramData;
    GPUHistogram: THistogramData;
    Intersection: Double;          { Histogram intersection (0-1) }
    ChiSquaredStatistic: Double;   { Chi-squared divergence test }
    KullbackLeibler: Double;       { KL divergence between distributions }
    MaxBinDifference: Int64;       { Maximum count difference in any bin }
    MeanBinDifference: Double;     { Average count difference per bin }
    HistogramsMatch: Boolean;      { Histograms are statistically similar }
  end;

  { Per-channel histogram }
  TChannelHistogram = record
    Red: THistogramData;
    Green: THistogramData;
    Blue: THistogramData;
    Alpha: THistogramData;
  end;

  { Histogram comparator class }
  THistogramComparator = class(TObject)
  private
    FCPUHistogram: TChannelHistogram;
    FGPUHistogram: TChannelHistogram;
    FComparison: THistogramComparison;

    { STUB METHODS - Implementation Days 8-9 }
    procedure CalculateHistogramIntersection;
    procedure CalculateChiSquaredStatistic;
    procedure CalculateKLDivergence;
    procedure CompareBins;

  public
    constructor Create;
    destructor Destroy; override;

    { Histogram analysis }
    function CompareHistograms(
      const CPUHist: TChannelHistogram;
      const GPUHist: TChannelHistogram
    ): THistogramComparison;

    function ExtractHistogramFromImage(const Image: TImageData): TChannelHistogram;
    function HistogramsMatch(const Threshold: Double = 0.85): Boolean;

    { Properties }
    property Comparison: THistogramComparison read FComparison;
  end;

  { Quality validator class }
  TQualityValidator = class(TObject)
  private
    FCPUImage: TImageData;
    FGPUImage: TImageData;
    FQualityMetrics: TQualityMetrics;
    FHistogramComparator: THistogramComparator;
    FAcceptanceThreshold: Double;  { Default 0.90 for SSIM }

    { STUB METHODS - Implementation Days 8-9 }
    procedure CalculatePSNR;
    procedure CalculateSSIM;
    procedure CalculateColorAccuracy;
    procedure CalculateStatisticalDeviation;
    procedure DetermineQualityGrade;
    procedure CompileValidationNotes;

  public
    constructor Create;
    destructor Destroy; override;

    { Quality validation }
    function ValidateQuality(
      const CPUImage, GPUImage: TImageData;
      const IterationCount: Int64
    ): TQualityMetrics;

    function CompareImages(
      const CPUImage, GPUImage: TImageData
    ): TQualityMetrics;

    { Metric calculation helpers }
    function CalculateImagePSNR(const Ref, Test: TImageData): Double;
    function CalculateImageSSIM(const Ref, Test: TImageData): Double;
    function CalculateColorDifference(const Color1, Color2: LongWord): Double;

    { Acceptance testing }
    function IsQualityAcceptable(const Metrics: TQualityMetrics): Boolean;
    procedure SetAcceptanceThreshold(const Threshold: Double);

    { Properties }
    property Metrics: TQualityMetrics read FQualityMetrics;
    property HistogramComparator: THistogramComparator read FHistogramComparator;
  end;

  { Performance profiler class }
  TPerformanceProfiler = class(TObject)
  private
    FStartTime: TDateTime;
    FEndTime: TDateTime;
    FCPURenderTime: Integer;       { milliseconds }
    FGPURenderTime: Integer;       { milliseconds }
    FIterationsCPU: Int64;
    FIterationsGPU: Int64;

  public
    constructor Create;
    destructor Destroy; override;

    { CPU rendering measurement }
    procedure StartCPURender;
    procedure StopCPURender(const IterationCount: Int64);
    function GetCPURenderTime: Integer;
    function GetCPUIterationsPerSecond: Int64;

    { GPU rendering measurement }
    procedure StartGPURender;
    procedure StopGPURender(const IterationCount: Int64);
    function GetGPURenderTime: Integer;
    function GetGPUIterationsPerSecond: Int64;

    { Comparison }
    function GetSpeedupFactor: Double;
    function GetCPUTime: Integer;
    function GetGPUTime: Integer;

    { Properties }
    property CPURenderTimeMs: Integer read FCPURenderTime;
    property GPURenderTimeMs: Integer read FGPURenderTime;
    property CPUIterations: Int64 read FIterationsCPU;
    property GPUIterations: Int64 read FIterationsGPU;
  end;

  { Regression test case }
  TRegressionTestCase = record
    FlameID: string;             { Unique test flame identifier }
    FlameFilePath: string;       { Path to .flame file }
    Category: string;            { 'Simple', 'Complex', 'EdgeCase', 'Regression' }
    IterationCount: Int64;       { Expected iterations for this test }
    MinQualitySSIM: Double;      { Minimum acceptable SSIM score }
    MinQualityPSNR: Double;      { Minimum acceptable PSNR score }
    ExpectedSpeedup: Double;     { Expected GPU speedup factor }
    HasKnownIssues: Boolean;
    KnownIssueNotes: string;
  end;

  { Regression test suite }
  TRegressionTestSuite = class(TObject)
  private
    FTestCases: TList<TRegressionTestCase>;
    FResults: TList<string>;
    FQualityValidator: TQualityValidator;
    FPerformanceProfiler: TPerformanceProfiler;

  public
    constructor Create;
    destructor Destroy; override;

    { Test management }
    procedure AddTestCase(const TestCase: TRegressionTestCase);
    function GetTestCaseCount: Integer;
    function GetTestCase(const Index: Integer): TRegressionTestCase;

    { Test execution }
    function RunRegressionTest(const TestIndex: Integer): Boolean;
    function RunAllRegressionTests: Integer;  { Returns pass count }

    { Results reporting }
    function GetTestResults: string;
    procedure SaveResultsToFile(const FilePath: string);
    function GetSummaryReport: string;

    { Properties }
    property TestCaseCount: Integer read GetTestCaseCount;
  end;

implementation

{ THistogramComparator }

constructor THistogramComparator.Create;
begin
  inherited Create;
  FillChar(FCPUHistogram, SizeOf(FCPUHistogram), 0);
  FillChar(FGPUHistogram, SizeOf(FGPUHistogram), 0);
  FillChar(FComparison, SizeOf(FComparison), 0);
end;

destructor THistogramComparator.Destroy;
begin
  inherited Destroy;
end;

function THistogramComparator.CompareHistograms(
  const CPUHist: TChannelHistogram;
  const GPUHist: TChannelHistogram
): THistogramComparison;
begin
  FCPUHistogram := CPUHist;
  FGPUHistogram := GPUHist;

  { STUB: Implementation Days 8-9 }
  { 1. Calculate histogram intersection }
  CalculateHistogramIntersection;
  { 2. Calculate chi-squared statistic }
  CalculateChiSquaredStatistic;
  { 3. Calculate KL divergence }
  CalculateKLDivergence;
  { 4. Compare individual bins }
  CompareBins;
  { 5. Determine if histograms match }
  FComparison.HistogramsMatch := FComparison.Intersection >= 0.85;

  Result := FComparison;
end;

function THistogramComparator.ExtractHistogramFromImage(const Image: TImageData): TChannelHistogram;
var
  X, Y: Integer;
  Pixel: LongWord;
begin
  FillChar(Result, SizeOf(Result), 0);

  for Y := 0 to Image.Height - 1 do
  begin
    for X := 0 to Image.Width - 1 do
    begin
      Pixel := Image.PixelData[Y * Image.Width + X];
      
      Inc(Result.Red[(Pixel shr 16) and $FF]);
      Inc(Result.Green[(Pixel shr 8) and $FF]);
      Inc(Result.Blue[Pixel and $FF]);
      Inc(Result.Alpha[(Pixel shr 24) and $FF]);
    end;
  end;
end;

function THistogramComparator.HistogramsMatch(const Threshold: Double = 0.85): Boolean;
begin
  Result := FComparison.Intersection >= Threshold;
end;

procedure THistogramComparator.CalculateHistogramIntersection;
var
  i: Integer;
  Intersection: Double;
  H1Sum, H2Sum: Int64;
begin
  Intersection := 0.0;
  H1Sum := 0;
  H2Sum := 0;

  for i := 0 to 255 do
  begin
    Intersection := Intersection + Sqrt(FCPUHistogram.Red[i] * FGPUHistogram.Red[i]);
    H1Sum := H1Sum + FCPUHistogram.Red[i];
    H2Sum := H2Sum + FGPUHistogram.Red[i];
  end;

  if (H1Sum > 0) and (H2Sum > 0) then
    FComparison.Intersection := Intersection / Sqrt(H1Sum * H2Sum)
  else
    FComparison.Intersection := 0.0;
end;

procedure THistogramComparator.CalculateChiSquaredStatistic;
var
  i: Integer;
  H1, H2: Int64;
begin
  FComparison.ChiSquaredStatistic := 0.0;

  for i := 0 to 255 do
  begin
    H1 := FCPUHistogram.Red[i];
    H2 := FGPUHistogram.Red[i];
    
    if (H1 + H2) > 0 then
      FComparison.ChiSquaredStatistic :=
        FComparison.ChiSquaredStatistic +
        (Sqr(H1 - H2) / (H1 + H2));
  end;
end;

procedure THistogramComparator.CalculateKLDivergence;
var
  i: Integer;
  P, Q: Double;
  H1Sum, H2Sum: Int64;
begin
  FComparison.KullbackLeibler := 0.0;
  H1Sum := 0;
  H2Sum := 0;

  for i := 0 to 255 do
  begin
    H1Sum := H1Sum + FCPUHistogram.Red[i];
    H2Sum := H2Sum + FGPUHistogram.Red[i];
  end;

  if (H1Sum > 0) and (H2Sum > 0) then
  begin
    for i := 0 to 255 do
    begin
      P := FCPUHistogram.Red[i] / H1Sum;
      Q := FGPUHistogram.Red[i] / H2Sum;
      
      if (P > 1e-10) and (Q > 1e-10) then
        FComparison.KullbackLeibler :=
          FComparison.KullbackLeibler + P * Ln(P / Q);
    end;
  end;
end;

procedure THistogramComparator.CompareBins;
var
  i: Integer;
  Diff: Int64;
  TotalDiff: Int64;
begin
  FComparison.MaxBinDifference := 0;
  TotalDiff := 0;

  for i := 0 to 255 do
  begin
    Diff := Abs(FCPUHistogram.Red[i] - FGPUHistogram.Red[i]);
    if Diff > FComparison.MaxBinDifference then
      FComparison.MaxBinDifference := Diff;
    TotalDiff := TotalDiff + Diff;
  end;

  FComparison.MeanBinDifference := TotalDiff / 256;
end;

{ TQualityValidator }

constructor TQualityValidator.Create;
begin
  inherited Create;
  FHistogramComparator := THistogramComparator.Create;
  FAcceptanceThreshold := 0.90;  { SSIM >= 0.90 }
  SetLength(FCPUImage.PixelData, 0);
  SetLength(FGPUImage.PixelData, 0);
end;

destructor TQualityValidator.Destroy;
begin
  if Assigned(FHistogramComparator) then
    FreeAndNil(FHistogramComparator);
  SetLength(FCPUImage.PixelData, 0);
  SetLength(FGPUImage.PixelData, 0);
  inherited Destroy;
end;

function TQualityValidator.ValidateQuality(
  const CPUImage, GPUImage: TImageData;
  const IterationCount: Int64
): TQualityMetrics;
begin
  FCPUImage := CPUImage;
  FGPUImage := GPUImage;

  { STUB: Implementation Days 8-9 }
  { 1. Calculate PSNR }
  CalculatePSNR;
  { 2. Calculate SSIM }
  CalculateSSIM;
  { 3. Calculate color accuracy }
  CalculateColorAccuracy;
  { 4. Calculate statistical deviation }
  CalculateStatisticalDeviation;
  { 5. Determine quality grade }
  DetermineQualityGrade;
  { 6. Compile validation notes }
  CompileValidationNotes;
  { 7. Set acceptance status }
  FQualityMetrics.IsAcceptableQuality := IsQualityAcceptable(FQualityMetrics);

  Result := FQualityMetrics;
end;

function TQualityValidator.CompareImages(
  const CPUImage, GPUImage: TImageData
): TQualityMetrics;
begin
  Result := ValidateQuality(CPUImage, GPUImage, 0);
end;

function TQualityValidator.CalculateImagePSNR(const Ref, Test: TImageData): Double;
var
  MSE: Double;
  PixelCount: Integer;
  i: Integer;
  RefPixel, TestPixel: LongWord;
  RefR, RefG, RefB, TestR, TestG, TestB: Byte;
  Diff: Double;
  SumSquaredError: Double;
const
  MAX_PIXEL_VALUE = 255.0;
begin
  if Length(Ref.PixelData) <> Length(Test.PixelData) then
  begin
    Result := 0.0;
    Exit;
  end;

  PixelCount := Length(Ref.PixelData);
  if PixelCount = 0 then
  begin
    Result := 0.0;
    Exit;
  end;

  SumSquaredError := 0.0;

  for i := 0 to PixelCount - 1 do
  begin
    RefPixel := Ref.PixelData[i];
    TestPixel := Test.PixelData[i];

    RefR := (RefPixel shr 16) and $FF;
    RefG := (RefPixel shr 8) and $FF;
    RefB := RefPixel and $FF;

    TestR := (TestPixel shr 16) and $FF;
    TestG := (TestPixel shr 8) and $FF;
    TestB := TestPixel and $FF;

    Diff := RefR - TestR;
    SumSquaredError := SumSquaredError + Diff * Diff;
    Diff := RefG - TestG;
    SumSquaredError := SumSquaredError + Diff * Diff;
    Diff := RefB - TestB;
    SumSquaredError := SumSquaredError + Diff * Diff;
  end;

  MSE := SumSquaredError / (PixelCount * 3);

  if MSE < 1e-10 then
    Result := 100.0
  else
    Result := 20.0 * Log10(MAX_PIXEL_VALUE / Sqrt(MSE));
end;

function TQualityValidator.CalculateImageSSIM(const Ref, Test: TImageData): Double;
var
  RefMean, TestMean: Double;
  RefVariance, TestVariance, Covariance: Double;
  i, j: Integer;
  WindowSize: Integer;
  RefSum, TestSum: Double;
  RefSumSq, TestSumSq, Cov: Double;
  SSIM: Double;
  Count: Integer;
  RefPixel, TestPixel: LongWord;
  RefVal, TestVal: Double;
const
  C1 = 6.5025;
  C2 = 58.5225;
  WINDOW_SIZE = 8;
begin
  if Length(Ref.PixelData) <> Length(Test.PixelData) then
  begin
    Result := 0.0;
    Exit;
  end;

  if Length(Ref.PixelData) = 0 then
  begin
    Result := 0.0;
    Exit;
  end;

  SSIM := 0.0;
  Count := 0;
  WindowSize := WINDOW_SIZE;

  i := 0;
  while i + WindowSize < Length(Ref.PixelData) do
  begin
    RefSum := 0.0;
    TestSum := 0.0;
    RefSumSq := 0.0;
    TestSumSq := 0.0;
    Cov := 0.0;

    for j := 0 to WindowSize - 1 do
    begin
      RefPixel := Ref.PixelData[i + j];
      TestPixel := Test.PixelData[i + j];

      RefVal := ((RefPixel shr 16) and $FF) / 255.0;
      TestVal := ((TestPixel shr 16) and $FF) / 255.0;

      RefSum := RefSum + RefVal;
      TestSum := TestSum + TestVal;
      RefSumSq := RefSumSq + RefVal * RefVal;
      TestSumSq := TestSumSq + TestVal * TestVal;
      Cov := Cov + RefVal * TestVal;
    end;

    RefMean := RefSum / WindowSize;
    TestMean := TestSum / WindowSize;
    RefVariance := (RefSumSq / WindowSize) - (RefMean * RefMean);
    TestVariance := (TestSumSq / WindowSize) - (TestMean * TestMean);
    Covariance := (Cov / WindowSize) - (RefMean * TestMean);

    SSIM := SSIM + ((2 * RefMean * TestMean + C1) * (2 * Covariance + C2)) /
      ((RefMean * RefMean + TestMean * TestMean + C1) *
       (RefVariance + TestVariance + C2));

    Inc(Count);
    Inc(i, WindowSize);
  end;

  if Count > 0 then
    Result := SSIM / Count
  else
    Result := 0.0;
end;

function TQualityValidator.CalculateColorDifference(const Color1, Color2: LongWord): Double;
var
  R1, G1, B1, R2, G2, B2: Byte;
  DR, DG, DB: Double;
begin
  R1 := (Color1 shr 16) and $FF;
  G1 := (Color1 shr 8) and $FF;
  B1 := Color1 and $FF;

  R2 := (Color2 shr 16) and $FF;
  G2 := (Color2 shr 8) and $FF;
  B2 := Color2 and $FF;

  DR := (R1 - R2) / 255.0;
  DG := (G1 - G2) / 255.0;
  DB := (B1 - B2) / 255.0;

  Result := Sqrt(DR * DR + DG * DG + DB * DB) / Sqrt(3.0);
end;

function TQualityValidator.IsQualityAcceptable(const Metrics: TQualityMetrics): Boolean;
begin
  { Quality acceptance criteria }
  Result := (Metrics.SSIM >= FAcceptanceThreshold) and
            (Metrics.PSNR >= 20.0) and
            (Metrics.HistogramIntersection >= 0.85) and
            (Metrics.StatisticalDeviation <= 5.0);
end;

procedure TQualityValidator.SetAcceptanceThreshold(const Threshold: Double);
begin
  if (Threshold >= 0.0) and (Threshold <= 1.0) then
    FAcceptanceThreshold := Threshold
  else
    raise Exception.Create('Acceptance threshold must be between 0.0 and 1.0');
end;

procedure TQualityValidator.CalculatePSNR;
begin
  { STUB: Days 8-9 Implementation }
  FQualityMetrics.PSNR := CalculateImagePSNR(FCPUImage, FGPUImage);
end;

procedure TQualityValidator.CalculateSSIM;
begin
  { STUB: Days 8-9 Implementation }
  FQualityMetrics.SSIM := CalculateImageSSIM(FCPUImage, FGPUImage);
end;

procedure TQualityValidator.CalculateColorAccuracy;
var
  i: Integer;
  ColorDiff: Double;
  TotalDiff: Double;
  Count: Integer;
  RefPixel, TestPixel: LongWord;
  RefA, TestA: Byte;
begin
  if Length(FCPUImage.PixelData) <> Length(FGPUImage.PixelData) then
  begin
    FQualityMetrics.ColorAccuracy := 0.0;
    FQualityMetrics.AlphaAccuracy := 0.0;
    Exit;
  end;

  TotalDiff := 0.0;
  Count := 0;
  var AlphaDiffSum := 0.0;
  var AlphaCount := 0;

  for i := 0 to Length(FCPUImage.PixelData) - 1 do
  begin
    RefPixel := FCPUImage.PixelData[i];
    TestPixel := FGPUImage.PixelData[i];

    ColorDiff := CalculateColorDifference(RefPixel, TestPixel);
    TotalDiff := TotalDiff + ColorDiff;
    Inc(Count);

    RefA := (RefPixel shr 24) and $FF;
    TestA := (TestPixel shr 24) and $FF;
    AlphaDiffSum := AlphaDiffSum + Abs(RefA - TestA) / 255.0;
    Inc(AlphaCount);
  end;

  if Count > 0 then
    FQualityMetrics.ColorAccuracy := 1.0 - (TotalDiff / Count)
  else
    FQualityMetrics.ColorAccuracy := 0.0;

  if AlphaCount > 0 then
    FQualityMetrics.AlphaAccuracy := 1.0 - (AlphaDiffSum / AlphaCount)
  else
    FQualityMetrics.AlphaAccuracy := 0.0;
end;

procedure TQualityValidator.CalculateStatisticalDeviation;
var
  i: Integer;
  SumSquaredError: Double;
  MaxError: Double;
  PixelError: Double;
  Ref, Test: Byte;
  PixelCount: Integer;
begin
  if Length(FCPUImage.PixelData) <> Length(FGPUImage.PixelData) then
  begin
    FQualityMetrics.StatisticalDeviation := 100.0;
    FQualityMetrics.MaxPixelError := 255.0;
    FQualityMetrics.MeanSquaredError := 65025.0;
    Exit;
  end;

  PixelCount := Length(FCPUImage.PixelData) * 3;
  SumSquaredError := 0.0;
  MaxError := 0.0;

  for i := 0 to Length(FCPUImage.PixelData) - 1 do
  begin
    Ref := (FCPUImage.PixelData[i] shr 16) and $FF;
    Test := (FGPUImage.PixelData[i] shr 16) and $FF;
    PixelError := Abs(Ref - Test);
    SumSquaredError := SumSquaredError + PixelError * PixelError;
    if PixelError > MaxError then
      MaxError := PixelError;

    Ref := (FCPUImage.PixelData[i] shr 8) and $FF;
    Test := (FGPUImage.PixelData[i] shr 8) and $FF;
    PixelError := Abs(Ref - Test);
    SumSquaredError := SumSquaredError + PixelError * PixelError;
    if PixelError > MaxError then
      MaxError := PixelError;

    Ref := FCPUImage.PixelData[i] and $FF;
    Test := FGPUImage.PixelData[i] and $FF;
    PixelError := Abs(Ref - Test);
    SumSquaredError := SumSquaredError + PixelError * PixelError;
    if PixelError > MaxError then
      MaxError := PixelError;
  end;

  FQualityMetrics.MeanSquaredError := SumSquaredError / PixelCount;
  FQualityMetrics.MaxPixelError := MaxError;
  FQualityMetrics.StatisticalDeviation := (Sqrt(FQualityMetrics.MeanSquaredError) / 255.0) * 100.0;
end;

procedure TQualityValidator.DetermineQualityGrade;
begin
  { STUB: Days 8-9 Implementation }
  { Assign quality grade based on SSIM and PSNR }
  if FQualityMetrics.SSIM >= 0.95 then
    FQualityMetrics.QualityGrade := 'EXCELLENT'
  else if FQualityMetrics.SSIM >= 0.90 then
    FQualityMetrics.QualityGrade := 'GOOD'
  else if FQualityMetrics.SSIM >= 0.80 then
    FQualityMetrics.QualityGrade := 'ACCEPTABLE'
  else
    FQualityMetrics.QualityGrade := 'POOR';
end;

procedure TQualityValidator.CompileValidationNotes;
var
  Notes: string;
begin
  Notes := Format('GPU vs CPU Quality Validation Report'#13#10 +
    '========================================='#13#10 +
    'PSNR: %.2f dB (Target: >= 20.0 dB)'#13#10 +
    'SSIM: %.4f (Target: >= %.2f)'#13#10 +
    'Quality Grade: %s'#13#10 +
    'Histogram Intersection: %.4f (Target: >= 0.85)'#13#10 +
    'Color Accuracy: %.2f%% (RGB Channels)'#13#10 +
    'Alpha Accuracy: %.2f%% (Alpha Channel)'#13#10 +
    'Statistical Deviation: %.2f%% (Target: <= 5.0%%)'#13#10 +
    'Max Pixel Error: %d / 255'#13#10 +
    'Mean Squared Error: %.2f'#13#10 +
    'Chi-Squared: %.4f'#13#10 +
    'KL Divergence: %.4f'#13#10 +
    'Status: %s',
    [FQualityMetrics.PSNR,
     FQualityMetrics.SSIM,
     FAcceptanceThreshold,
     FQualityMetrics.QualityGrade,
     FQualityMetrics.HistogramIntersection,
     FQualityMetrics.ColorAccuracy * 100.0,
     FQualityMetrics.AlphaAccuracy * 100.0,
     FQualityMetrics.StatisticalDeviation,
     Trunc(FQualityMetrics.MaxPixelError),
     FQualityMetrics.MeanSquaredError,
     FHistogramComparator.Comparison.ChiSquaredStatistic,
     FHistogramComparator.Comparison.KullbackLeibler,
     IfThen(FQualityMetrics.IsAcceptableQuality, 'PASS', 'REVIEW')]);

  FQualityMetrics.ValidationNotes := Notes;
end;

{ TPerformanceProfiler }

constructor TPerformanceProfiler.Create;
begin
  inherited Create;
  FStartTime := 0;
  FEndTime := 0;
  FCPURenderTime := 0;
  FGPURenderTime := 0;
  FIterationsCPU := 0;
  FIterationsGPU := 0;
end;

destructor TPerformanceProfiler.Destroy;
begin
  inherited Destroy;
end;

procedure TPerformanceProfiler.StartCPURender;
begin
  FStartTime := Now;
end;

procedure TPerformanceProfiler.StopCPURender(const IterationCount: Int64);
begin
  FEndTime := Now;
  FCPURenderTime := Trunc((FEndTime - FStartTime) * 24 * 60 * 60 * 1000);
  FIterationsCPU := IterationCount;
end;

function TPerformanceProfiler.GetCPURenderTime: Integer;
begin
  Result := FCPURenderTime;
end;

function TPerformanceProfiler.GetCPUIterationsPerSecond: Int64;
begin
  if FCPURenderTime > 0 then
    Result := (FIterationsCPU * 1000) div FCPURenderTime
  else
    Result := 0;
end;

procedure TPerformanceProfiler.StartGPURender;
begin
  FStartTime := Now;
end;

procedure TPerformanceProfiler.StopGPURender(const IterationCount: Int64);
begin
  FEndTime := Now;
  FGPURenderTime := Trunc((FEndTime - FStartTime) * 24 * 60 * 60 * 1000);
  FIterationsGPU := IterationCount;
end;

function TPerformanceProfiler.GetGPURenderTime: Integer;
begin
  Result := FGPURenderTime;
end;

function TPerformanceProfiler.GetGPUIterationsPerSecond: Int64;
begin
  if FGPURenderTime > 0 then
    Result := (FIterationsGPU * 1000) div FGPURenderTime
  else
    Result := 0;
end;

function TPerformanceProfiler.GetSpeedupFactor: Double;
begin
  if FGPURenderTime > 0 then
    Result := FCPURenderTime / FGPURenderTime
  else
    Result := 0.0;
end;

function TPerformanceProfiler.GetCPUTime: Integer;
begin
  Result := FCPURenderTime;
end;

function TPerformanceProfiler.GetGPUTime: Integer;
begin
  Result := FGPURenderTime;
end;

{ TRegressionTestSuite }

constructor TRegressionTestSuite.Create;
begin
  inherited Create;
  FTestCases := TList<TRegressionTestCase>.Create;
  FResults := TList<string>.Create;
  FQualityValidator := TQualityValidator.Create;
  FPerformanceProfiler := TPerformanceProfiler.Create;
end;

destructor TRegressionTestSuite.Destroy;
begin
  if Assigned(FTestCases) then
    FreeAndNil(FTestCases);
  if Assigned(FResults) then
    FreeAndNil(FResults);
  if Assigned(FQualityValidator) then
    FreeAndNil(FQualityValidator);
  if Assigned(FPerformanceProfiler) then
    FreeAndNil(FPerformanceProfiler);
  inherited Destroy;
end;

procedure TRegressionTestSuite.AddTestCase(const TestCase: TRegressionTestCase);
begin
  FTestCases.Add(TestCase);
end;

function TRegressionTestSuite.GetTestCaseCount: Integer;
begin
  Result := FTestCases.Count;
end;

function TRegressionTestSuite.GetTestCase(const Index: Integer): TRegressionTestCase;
begin
  Result := FTestCases[Index];
end;

function TRegressionTestSuite.RunRegressionTest(const TestIndex: Integer): Boolean;
begin
  { STUB: Days 8-9 Implementation }
  { 1. Load test flame from TestCases[TestIndex].FlameFilePath }
  { 2. Render with CPU }
  { 3. Render with GPU }
  { 4. Validate quality metrics }
  { 5. Store result }
  { 6. Return success/failure }
  Result := False;
end;

function TRegressionTestSuite.RunAllRegressionTests: Integer;
begin
  { STUB: Days 8-9 Implementation }
  { 1. Loop through all test cases }
  { 2. Run each test with RunRegressionTest }
  { 3. Count successful tests }
  { 4. Return pass count }
  Result := 0;
end;

function TRegressionTestSuite.GetTestResults: string;
begin
  { STUB: Days 8-9 Implementation }
  Result := 'No results yet';
end;

procedure TRegressionTestSuite.SaveResultsToFile(const FilePath: string);
begin
  { STUB: Days 8-9 Implementation }
  { Write GetTestResults to file }
end;

function TRegressionTestSuite.GetSummaryReport: string;
begin
  { STUB: Days 8-9 Implementation }
  Result := 'Test suite not yet executed';
end;

end.
