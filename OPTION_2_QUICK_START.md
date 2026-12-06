# Option 2 – Quick Start Guide

## Objective
Build a **single executable** `Apophysis7X-GPU-Progressive.exe` with integrated GPU rendering, Pause/Resume/Stop controls, and quality metrics.

**Timeline:** 10 days  
**Branch:** `phase-4-5-gpu-implementation`  
**No separate component tester** – Just one powerful executable

---

## Prerequisites

### Windows Machine Required
✓ Windows 10/11 or Windows Server 2016+  
✓ GPU with DirectX 11 support (or fallback to CPU)  
✓ 4+ GB RAM  
✓ 2+ GB disk space

### Software to Install
1. **Delphi XE7+** (Community Edition free)
   - Download: https://www.embarcadero.com/products/delphi/community-edition
   - Install to default location: `C:\Program Files\Embarcadero\Studio\XX`

2. **DirectX 11 SDK**
   - Download: https://www.microsoft.com/en-us/download/details.aspx?id=6812
   - Or use: Windows 10/11 built-in DirectX

3. **Git for Windows**
   - Download: https://git-scm.com/download/win
   - Add to PATH

---

## Step 1: Prepare Windows Environment (Day 0, 1-2 hours)

```batch
:: Install Delphi XE7 Community Edition
:: Install DirectX 11 SDK
:: Install Git for Windows
:: Restart Windows after SDK installation

:: Verify installations
delphi --version
where git
```

---

## Step 2: Clone and Checkout Branch (Day 1, 10 minutes)

```batch
:: On Windows machine
cd C:\Dev
git clone https://github.com/thevisualstoriesstudio/apophysis-7x-GPU-WIP
cd apophysis-7x-GPU-WIP
git checkout phase-4-5-gpu-implementation

:: Verify branch
git branch -vv
```

**Expected output:**
```
* phase-4-5-gpu-implementation
  master
  phase-0-1-complete
  phase-3-directx-integration
```

---

## Step 3: Compile Phase 4 Framework (Days 1-2, 2-3 hours)

### Option A: Windows Batch Script (Easiest)

```batch
cd C:\Dev\apophysis-7x-GPU-WIP
cd src\GPU
build-gpu.cmd

:: Expected: Framework.dll compiled successfully
```

### Option B: Delphi IDE (Alternative)

1. Open Delphi XE7
2. File → Open Project
3. Navigate to: `src/GPU/GPUFramework.dpr`
4. Project → Compile
5. Expected: 0 errors, N warnings OK
6. Binaries in: `bin/x64/Release/`

### Option C: Command Line (Manual)

```batch
cd src\GPU

:: Compile library
dcc64.exe -B -Q -DCPU64 ^
  -U"C:\Program Files\Embarcadero\Studio\XX\lib\win64\release" ^
  -U"C:\Program Files\Embarcadero\Studio\XX\source" ^
  -U"src\GPU" ^
  -E"bin\x64\Release" ^
  GPUFramework.dpr
```

---

## Step 4: Verify Phase 4 Compilation (Day 2, 10 minutes)

```batch
cd bin\x64\Release

:: Check files exist
dir Framework.dll
dir GPUTests.exe (if running tests)

:: Run tests (optional)
GPUTests.exe
:: Expected: "15/15 TESTS PASSED"
```

---

## Step 5: Begin Phase 4B – GUI Integration (Days 3-4, 4 hours)

After Phase 4A compiles successfully:

1. Open Apophysis main project in Delphi
2. Add GPU rendering option to main menu
3. Create TGPUProgressiveRenderingThread class
4. Add Pause/Resume/Stop buttons to render dialog
5. Connect GPU renderer to image display

**Key files to modify:**
- `Apophysis.dpr` (main project)
- `Main.pas` (menu additions)
- `RenderThread.pas` (new thread class)
- `ImageMaker.pas` (display updates)

---

## Step 6: Implement Phase 5A – Flame Conversion (Day 5, 6 hours)

Implement 8 methods in `GPUApophysisAdapter.pas`:

1. `LoadFlameFromFile(filename)` – Parse XML
2. `ConvertFlameToGPUFormat()` – Transform to GPU buffers
3. `ConvertVariationsToGPU()` – Parameter transfer
4. `CreateGradientTexture()` – Color gradient
5. `InitializeRandomSeed()` – RNG setup
6. `GetTransformCount()` – Query
7. `GetVariationName(idx)` – Query
8. `IsVariationSupported(name)` – Query

**Testing:**
```
Load test flames from repository/examples/
Verify transforms match originals
Verify gradients convert correctly
```

---

## Step 7: Implement Phase 5B – Progressive Rendering (Day 6, 8 hours)

Implement core rendering loop in `GPUProgressiveRenderingThread.pas`:

1. `ExecuteProgressiveRender()` – Main loop
2. Batch execution (1M iterations/batch)
3. Histogram accumulation
4. Progressive preview update
5. Pause/Resume state preservation

**Testing:**
```
Render simple flame (e.g., julia)
Watch image improve over time
Test Pause button (preserve state)
Test Resume button (continue rendering)
Test Stop button (clean shutdown)
```

---

## Step 8: Implement Phase 5C – Quality Validation (Days 7-8, 12 hours)

Implement 10+ methods in `QualityValidator.pas`:

1. `RetrieveAccumulatedHistogram()` – Get GPU histogram
2. `CompareWithCPUOutput()` – GPU vs CPU comparison
3. `CalculatePSNR()` – Peak signal-to-noise ratio
4. `CalculateSSIM()` – Structural similarity
5. `ProfileGPUPerformance()` – GPU speed test
6. `ProfileCPUPerformance()` – CPU speed test
7. `GenerateCompatibilityMatrix()` – Feature report
8. `ValidateColorAccuracy()` – Color fidelity
9. `ValidateDensityDistribution()` – Density check
10. `GenerateQualityReport()` – Final report

**Testing:**
```
Render 5 test flames on GPU and CPU
Measure PSNR (target > 45 dB)
Measure SSIM (target > 0.95)
Compare iterations/second
Generate quality report
```

---

## Step 9: Implement Phase 5D – Error Handling (Day 9, 4 hours)

Add robustness to `GPUProgressiveRenderingThread.pas`:

1. GPU device availability check
2. Memory allocation fallback
3. Shader compilation error handling
4. Automatic CPU fallback
5. User notification system

**Testing:**
```
Test on GPU-less machine (if available)
Verify fallback to CPU works
Check error messages are clear
Render successfully on CPU fallback
```

---

## Step 10: Final Packaging (Day 10, 2 hours)

Create final executable `Apophysis7X-GPU-Progressive.exe`:

1. Clean build in Release mode
2. Run final test suite
3. Verify all features work:
   - Load flame files ✓
   - Progressive rendering ✓
   - Pause/Resume/Stop ✓
   - GPU metrics ✓
   - CPU fallback ✓
4. Create standalone ZIP package
5. Test on multiple machines (if possible)

**Build command:**
```batch
cd src
msbuild Apophysis-GPU.sln /p:Configuration=Release /p:Platform=x64

:: Output: bin\x64\Release\Apophysis7X-GPU-Progressive.exe
```

---

## Daily Commits

| Day | Commit Message | Branch |
|-----|---|---|
| 1-2 | "Phase 4A: Windows compilation successful" | phase-4-5-gpu-implementation |
| 3-4 | "Phase 4B: GUI integration & render thread" | phase-4-5-gpu-implementation |
| 5 | "Phase 5A: Flame conversion working" | phase-4-5-gpu-implementation |
| 6 | "Phase 5B: Progressive rendering loop" | phase-4-5-gpu-implementation |
| 7-8 | "Phase 5C: Quality validation & metrics" | phase-4-5-gpu-implementation |
| 9 | "Phase 5D: Error handling & fallback" | phase-4-5-gpu-implementation |
| 10 | "Phase 5E: Final executable ready" | phase-4-5-gpu-implementation |

---

## Testing Checklist

### Phase 4 (Framework)
- [ ] Delphi XE7+ installed
- [ ] DirectX 11 SDK installed
- [ ] GPUFramework.dpr compiles
- [ ] Framework.dll created in bin/x64/Release
- [ ] 15 GPU unit tests pass

### Phase 4B (GUI Integration)
- [ ] GPU menu option appears in Apophysis
- [ ] GPU rendering button works
- [ ] Render dialog opens
- [ ] Pause/Resume/Stop buttons visible

### Phase 5A (Flame Conversion)
- [ ] Load julia.flame successfully
- [ ] Load lorentz.flame successfully
- [ ] Transform counts match
- [ ] Gradient colors convert
- [ ] Parameters transfer correctly

### Phase 5B (Progressive Rendering)
- [ ] Rendering starts immediately
- [ ] Image improves over time
- [ ] Pause button works
- [ ] Resume continues from pause
- [ ] Stop cleans up gracefully

### Phase 5C (Quality Metrics)
- [ ] PSNR > 45 dB for test flames
- [ ] SSIM > 0.95 for test flames
- [ ] GPU faster than CPU (10-50x typical)
- [ ] Quality report generated

### Phase 5D (Error Handling)
- [ ] GPU device unavailable → CPU fallback
- [ ] Memory error → Graceful message
- [ ] Shader error → Clear notification
- [ ] Can continue with CPU rendering

### Phase 5E (Final Testing)
- [ ] Executable starts
- [ ] Load file dialog works
- [ ] Rendering starts
- [ ] All controls responsive
- [ ] Metrics displayed
- [ ] Performance acceptable
- [ ] No crashes

---

## Key Files

**To Read:**
- `PHASE_4_5_IMPLEMENTATION_PLAN.md` – Detailed plan
- `PHASE_5_ARCHITECTURE.md` – Architecture spec
- `STATUS.md` – Project status

**To Implement:**
- `src/GPU/GPUProgressiveRenderingThread.pas` (new)
- `src/GPU/GPUApophysisAdapter.pas` (8 stubs)
- `src/GPU/QualityValidator.pas` (10+ stubs)
- `src/GPU/GPUConfig.pas` (new, configuration)

**Build Files:**
- `src/GPU/build-gpu.cmd` (Phase 4 build)
- `Apophysis-GPU.dproj` (main project)
- `build-gpu-final.cmd` (final build)

---

## Expected Result

**At the end of Day 10:**
- ✅ Single executable: `Apophysis7X-GPU-Progressive.exe`
- ✅ All features working
- ✅ Ready for testing
- ✅ Commits: 7 daily milestones
- ✅ Documentation: Architecture + quality report
- ✅ Performance: GPU rendering 10-50x faster than CPU

---

## Troubleshooting

### Delphi doesn't find DirectX SDK
```
Project → Options → Delphi Compiler → Search Path
Add: C:\Program Files (x86)\Microsoft DirectX SDK (June 2010)\Include
```

### Framework.dll compilation fails
```
Check DirectX headers are installed
Verify x64 platform is selected (not Win32)
Check all GPU units exist in src/GPU/
```

### GPU device not found
```
This is normal – will fallback to CPU
Make sure fallback code is implemented in Phase 5D
```

### Tests don't pass
```
Run tests individually to find which one fails
Review error message in test output
Check unit test code for expected behavior
```

---

## Success Criteria

You'll know you've succeeded when:

1. ✅ Executable exists: `Apophysis7X-GPU-Progressive.exe`
2. ✅ Loads and renders Apophysis flames
3. ✅ GPU rendering faster than CPU
4. ✅ Pause/Resume/Stop work correctly
5. ✅ Quality metrics (PSNR/SSIM) pass
6. ✅ Works with or without GPU
7. ✅ All 15 framework tests pass
8. ✅ Performance acceptable

---

## Questions?

Refer to:
- `PHASE_4_5_IMPLEMENTATION_PLAN.md` – Detailed plan
- `PHASE_5_ARCHITECTURE.md` – Architecture decisions
- `STATUS.md` – Overall project status
- Commit history for implementation examples

**Ready to begin Phase 4A on Windows. Good luck!**
