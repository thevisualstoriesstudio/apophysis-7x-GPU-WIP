# Phase 5C: Quality Validation & Performance Profiling

## Overview
Phase 5C (Days 7-8): Implement quality metrics (PSNR/SSIM) and performance profiling.

**Prerequisite:** Phase 5B complete (rendering loop working)  
**Goal:** Quality metrics and performance analysis operational  
**Expected Duration:** 2 days

## Phase 5C Tasks

### Day 7: Implement Quality Metrics

#### Task 1: Implement PSNR (Peak Signal-to-Noise Ratio)

**Location:** GPUQualityValidator.pas  
**Method:** TQualityValidator.CalculatePSNR()

**Purpose:**
- Measure quality of GPU rendering vs CPU reference
- Higher PSNR = higher quality (target > 45 dB)
- Compare pixel values between GPU and CPU renders

**Formula:**
```
MSE = (1/N) * Σ(GPU[i] - CPU[i])²
PSNR = 20 * log10(255 / sqrt(MSE))
```

**Expected Code:**
```delphi
function TQualityValidator.CalculatePSNR(
  const GPUImage, CPUReference: TBitmap): Single;
var
  MSE: Single;
  Diff: Int64;
  PixelCount: Integer;
  X, Y: Integer;
  GPUPixel, RefPixel: TRGBTriple;
begin
  if (GPUImage.Width <> CPUReference.Width) or
     (GPUImage.Height <> CPUReference.Height) then
    raise EValidationError.Create('Image dimensions mismatch');

  PixelCount := GPUImage.Width * GPUImage.Height;
  Diff := 0;

  for Y := 0 to GPUImage.Height - 1 do
  begin
    for X := 0 to GPUImage.Width - 1 do
    begin
      GPUPixel := GetPixelRGB(GPUImage, X, Y);
      RefPixel := GetPixelRGB(CPUReference, X, Y);

      Diff := Diff +
        SQR(Integer(GPUPixel.R) - Integer(RefPixel.R)) +
        SQR(Integer(GPUPixel.G) - Integer(RefPixel.G)) +
        SQR(Integer(GPUPixel.B) - Integer(RefPixel.B));
    end;
  end;

  MSE := Diff / (PixelCount * 3);

  if MSE < 0.0001 then
    Result := 100.0  // Perfect match
  else
    Result := 20.0 * Log10(255.0 * 255.0 / MSE);
end;
```

#### Task 2: Implement SSIM (Structural Similarity Index)

**Location:** GPUQualityValidator.pas  
**Method:** TQualityValidator.CalculateSSIM()

**Purpose:**
- Measure structural similarity to CPU reference
- Higher SSIM = more visually similar (target > 0.95)
- Accounts for human perception better than PSNR

**Formula:**
```
SSIM(X,Y) = (2*μx*μy + C1) * (2*σxy + C2) / ((μx² + μy² + C1) * (σx² + σy² + C2))
```

**Expected Code:**
```delphi
function TQualityValidator.CalculateSSIM(
  const GPUImage, CPUReference: TBitmap;
  WindowSize: Integer = 8): Single;
var
  TotalSSIM: Single;
  WindowCount: Integer;
  X, Y: Integer;
begin
  TotalSSIM := 0;
  WindowCount := 0;

  Y := 0;
  while Y + WindowSize <= GPUImage.Height do
  begin
    X := 0;
    while X + WindowSize <= GPUImage.Width do
    begin
      TotalSSIM := TotalSSIM +
        CalculateWindowSSIM(GPUImage, CPUReference, X, Y, WindowSize);
      Inc(WindowCount);
      Inc(X, WindowSize);
    end;
    Inc(Y, WindowSize);
  end;

  if WindowCount > 0 then
    Result := TotalSSIM / WindowCount
  else
    Result := 0;
end;

function TQualityValidator.CalculateWindowSSIM(
  const GPUImage, CPUReference: TBitmap;
  StartX, StartY, WindowSize: Integer): Single;
var
  MuX, MuY: Single;
  SigmaX, SigmaY: SigmaXY: Single;
  SigmaXY: Single;
  C1, C2: Single;
begin
  C1 := 6.5025;
  C2 := 58.5225;

  // Calculate local means
  MuX := CalculateLocalMean(GPUImage, StartX, StartY, WindowSize);
  MuY := CalculateLocalMean(CPUReference, StartX, StartY, WindowSize);

  // Calculate local variances
  SigmaX := CalculateLocalVariance(GPUImage, StartX, StartY, WindowSize, MuX);
  SigmaY := CalculateLocalVariance(CPUReference, StartX, StartY, WindowSize, MuY);

  // Calculate covariance
  SigmaXY := CalculateLocalCovariance(GPUImage, CPUReference,
    StartX, StartY, WindowSize, MuX, MuY);

  // SSIM formula
  Result := ((2 * MuX * MuY + C1) * (2 * SigmaXY + C2)) /
            ((MuX * MuX + MuY * MuY + C1) * (SigmaX + SigmaY + C2));
end;
```

### Day 8: Implement Performance Profiling

#### Task 3: Implement Performance Metrics

**Location:** GPUQualityValidator.pas  
**Method:** TQualityValidator.ProfileGPUPerformance()

**Purpose:**
- Measure GPU rendering speed
- Compare GPU vs CPU rendering time
- Target: GPU 10-50x faster than CPU

**Metrics to track:**
- Total render time (GPU)
- Time per batch
- Memory bandwidth used
- Throughput (samples/sec)
- Speedup ratio (CPU time / GPU time)

**Expected Code:**
```delphi
function TQualityValidator.ProfileGPUPerformance(
  const FlameData: TApophysisFlameData;
  TargetIterations: Integer): TPerformanceMetrics;
var
  GPUStartTime, GPUEndTime: TDateTime;
  CPUStartTime, CPUEndTime: TDateTime;
  GPUResult: TBitmap;
  CPUResult: TBitmap;
begin
  Result := Default(TPerformanceMetrics);

  try
    // GPU rendering
    GPUStartTime := Now;
    GPUResult := RenderFlameGPU(FlameData, TargetIterations);
    GPUEndTime := Now;

    // CPU rendering (reference)
    CPUStartTime := Now;
    CPUResult := RenderFlameCPU(FlameData, TargetIterations);
    CPUEndTime := Now;

    // Calculate metrics
    Result.GPUTimeMs := MilliSecondsBetween(GPUEndTime, GPUStartTime);
    Result.CPUTimeMs := MilliSecondsBetween(CPUEndTime, CPUStartTime);
    Result.Speedup := Result.CPUTimeMs / Result.GPUTimeMs;
    Result.ThroughputSamplesPerSec :=
      (TargetIterations * 1000.0) / Result.GPUTimeMs;

    // Quality comparison
    Result.PSNRvsCPU := CalculatePSNR(GPUResult, CPUResult);
    Result.SSIMvsCPU := CalculateSSIM(GPUResult, CPUResult);

    // Memory metrics
    Result.MemoryUsedMB := CalculateGPUMemoryUsed / (1024 * 1024);

  finally
    GPUResult.Free;
    CPUResult.Free;
  end;
end;
```

#### Task 4: Create Performance Report

**Location:** New file: GPUPerformanceReport.pas  
**Purpose:**
- Format and display performance metrics
- Compare against targets
- Identify bottlenecks

**Expected Output:**
```
GPU Performance Report
======================
Test Case: Julia2.flame
Target Iterations: 1,000,000
Resolution: 1920x1080

Timing:
  GPU Time:    125.4 ms
  CPU Time:  1,254.0 ms
  Speedup:    10.0x

Quality (GPU vs CPU):
  PSNR:  48.5 dB    (target > 45.0) ✓
  SSIM:  0.967      (target > 0.95)  ✓

Performance:
  Throughput:  7.98M samples/sec
  Memory Used: 256.3 MB
  Batch Size:  256k samples

Verdict: PASS - GPU 10x faster, quality excellent
```

## Phase 5C Testing

### Test Cases
```
Test 1: PSNR Calculation
  - Render identical scenes on GPU and CPU
  - Calculate PSNR
  - Verify PSNR > 45 dB

Test 2: SSIM Calculation
  - Render on GPU and CPU
  - Calculate SSIM
  - Verify SSIM > 0.95

Test 3: Performance Profiling
  - Measure GPU vs CPU timing
  - Verify GPU 10x+ faster
  - Verify stable performance

Test 4: Multiple Flames
  - Test simple flames
  - Test complex flames
  - Test different resolutions
  - Verify consistent quality

Test 5: Quality Report
  - Generate HTML report
  - Verify all metrics present
  - Verify format readable
```

## Phase 5C Deliverables

After Days 7-8:
- [ ] PSNR calculation implemented
- [ ] SSIM calculation implemented
- [ ] Performance profiling working
- [ ] Quality metrics > targets (PSNR > 45, SSIM > 0.95)
- [ ] GPU speedup 10-50x
- [ ] Performance reports generated
- [ ] All tests PASS
- [ ] Ready for Phase 5D: Error handling

## Commit Points

**End of Day 7:**
```
git add .
git commit -m "Phase 5C Day 7: Implement PSNR and SSIM quality metrics"
```

**End of Day 8:**
```
git add .
git commit -m "Phase 5C Day 8: Add performance profiling and reporting"
```

## Success Metrics

✓ PSNR metrics calculate correctly  
✓ SSIM metrics calculate correctly  
✓ Quality metrics exceed targets  
✓ GPU rendering 10-50x faster than CPU  
✓ Performance stable across runs  
✓ Reports generated and readable  
✓ No quality loss vs CPU reference  
✓ Ready for final phases
