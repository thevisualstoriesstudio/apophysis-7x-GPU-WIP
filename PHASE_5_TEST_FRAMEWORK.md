# Phase 5: Testing Framework & Procedures

## Unit Testing Procedures

### 1. GPU Adapter Tests (GPUApophysisAdapter.pas)

**Test: Device Initialization**
```
Procedure:
1. Call InitializeGPUDevice()
2. Verify GPU device is selected
3. Check device capabilities
4. Confirm memory available

Expected: Device initialized without errors
Status: [ ] Ready to execute
```

**Test: GPU Capability Validation**
```
Procedure:
1. Call ValidateGPUCapabilities()
2. Check DirectX 11 support
3. Verify shader model 5.0
4. Confirm memory >= 1GB

Expected: Capabilities validated correctly
Status: [ ] Ready to execute
```

**Test: Rendering Mode Selection**
```
Procedure:
1. Set gmGPUOnly mode
2. Call SetGPURenderingMode()
3. Verify adapter uses GPU
4. Test fallback to gmGPUPreferred
5. Test fallback to gmCPUOnly

Expected: Modes switch correctly
Status: [ ] Ready to execute
```

### 2. GPU Progressive Renderer Tests

**Test: Batch Rendering**
```
Procedure:
1. Initialize flame
2. Start rendering with batch size 1,000,000
3. Execute first batch
4. Verify histogram updated
5. Execute second batch
6. Confirm accumulated data

Expected: Batches execute and accumulate
Status: [ ] Ready to execute
```

**Test: Pause/Resume**
```
Procedure:
1. Start rendering
2. After 2 batches, call Pause()
3. Verify rendering stops
4. Store accumulated state
5. Call Resume()
6. Verify rendering continues
7. Check accumulated data preserved

Expected: Pause/Resume preserves state
Status: [ ] Ready to execute
```

**Test: Stop**
```
Procedure:
1. Start rendering
2. After 1 batch, call Stop()
3. Verify rendering terminates
4. Check partial image preserved
5. Verify GPU resources freed

Expected: Stop terminates gracefully
Status: [ ] Ready to execute
```

### 3. Quality Validator Tests

**Test: PSNR Calculation**
```
Procedure:
1. Create reference image
2. Create test image
3. Call CalculateImagePSNR()
4. Verify result in range [0, 100]
5. Test identical images (PSNR = 100)
6. Test different images (PSNR < 100)

Expected: PSNR calculation accurate
Status: [ ] Ready to execute
```

**Test: SSIM Calculation**
```
Procedure:
1. Create reference image
2. Create test image
3. Call CalculateImageSSIM()
4. Verify result in range [0, 1.0]
5. Test identical images (SSIM = 1.0)
6. Test slightly different images (SSIM close to 1.0)

Expected: SSIM calculation accurate
Status: [ ] Ready to execute
```

**Test: Color Accuracy**
```
Procedure:
1. Create reference with known colors
2. Create test with same colors
3. Call CalculateColorAccuracy()
4. Verify metric in range [0, 1.0]
5. Test with color variations

Expected: Color accuracy metric accurate
Status: [ ] Ready to execute
```

### 4. Device Manager Tests

**Test: GPU Device Detection**
```
Procedure:
1. Call GetAvailableGPUDevices()
2. Verify device list not empty
3. Check device names
4. Verify device capabilities

Expected: Devices detected correctly
Status: [ ] Ready to execute
```

**Test: Device Selection**
```
Procedure:
1. Get available devices
2. Select first device
3. Call SelectDevice(deviceID)
4. Verify device is active
5. Test switching devices

Expected: Device selection works
Status: [ ] Ready to execute
```

---

## Integration Testing Procedures

### 1. Framework Integration

**Test: Adapter → Renderer**
```
Procedure:
1. Initialize GPUApophysisAdapter
2. Load test flame
3. Call RenderFlame()
4. Verify renderer receives flame
5. Check batches execute
6. Verify preview updates

Expected: Pipeline works end-to-end
Status: [ ] Ready to execute
```

**Test: Callback Integration**
```
Procedure:
1. Initialize rendering
2. Register progress callback
3. Start rendering
4. Verify callback called each batch
5. Check progress values increase
6. Verify completion callback

Expected: Callbacks fire correctly
Status: [ ] Ready to execute
```

**Test: Settings Persistence**
```
Procedure:
1. Set GPU settings (device, batch size, quality)
2. Save settings via GPUSettingsManager
3. Restart application
4. Load settings
5. Verify settings restored

Expected: Settings persist across runs
Status: [ ] Ready to execute
```

---

## System Testing Procedures

### 1. Build System Tests

**Test: GitHub Actions Workflow**
```
Procedure:
1. Push to phase-4-5-gpu-implementation
2. GitHub Actions triggers automatically
3. Wait for workflow completion
4. Download artifacts from GitHub Release
5. Verify archive contents
6. Check build report generated

Expected: Workflow executes successfully
Status: [ ] Ready to execute
```

**Test: Windows Build Process**
```
Prerequisites: Windows machine with Delphi XE7+
Procedure:
1. Download Apophysis7X-GPU-BuildSource.tar.gz
2. Extract archive
3. Open admin command prompt
4. Run: build.cmd
5. Wait for compilation (5-15 min)
6. Verify Release\Apophysis7X.exe exists
7. Check file size > 10MB

Expected: Executable created successfully
Status: [ ] Ready to execute when Windows available
```

**Test: Application Launch**
```
Procedure:
1. Run Apophysis7X.exe
2. Wait for main window
3. Load test flame
4. Verify GPU rendering available
5. Check settings dialog loads
6. Verify GPU device selection visible

Expected: Application starts and GPU controls visible
Status: [ ] Ready to execute
```

---

## Regression Testing Procedures

### 1. Flame Compatibility Tests

**Test: Standard Flames**
```
Test Flames:
- Simple linear transformation
- Multiple transformations with weighting
- Complex variations (spherical, sinusoid, etc)
- Color-mapped flames

Procedure for each:
1. Load flame in CPU mode
2. Render at 1920x1080, 10,000 iterations
3. Save reference image
4. Load same flame in GPU mode
5. Render at 1920x1080, 10,000 iterations
6. Save GPU image
7. Compare PSNR and SSIM
8. Document results

Expected: GPU output visually similar to CPU
Status: [ ] Ready to execute
```

---

## Test Execution Matrix

| Component | Test Type | Status | Notes |
|-----------|-----------|--------|-------|
| GPU Adapter | Unit | [ ] Pending | 4 tests |
| Renderer | Unit | [ ] Pending | 3 tests |
| Quality Validator | Unit | [ ] Pending | 3 tests |
| Device Manager | Unit | [ ] Pending | 2 tests |
| Integration | Integration | [ ] Pending | 3 tests |
| Workflow | System | [ ] Pending | 1 test |
| Windows Build | System | [ ] Pending | 2 tests |
| Flames | Regression | [ ] Pending | 5+ flames |

---

## Test Result Documentation

Each test should document:
- **Test Date:** YYYY-MM-DD
- **Tester Name:** 
- **Windows Version:** 
- **Delphi Version:** 
- **GPU Model:**
- **GPU Driver Version:**
- **Result:** PASS/FAIL
- **Notes:** Any observations
- **Performance Metrics:** (if applicable)
- **Issues Found:** (if any)

---

## Success Criteria Verification

After all tests complete:
- [ ] 95%+ tests pass
- [ ] No critical failures
- [ ] GPU and CPU outputs comparable
- [ ] Build process validated
- [ ] Application launches successfully
- [ ] Settings persist correctly
- [ ] Pause/Resume/Stop work correctly
- [ ] Quality metrics accurate

---

## Next Phase (After Testing)

If Phase 5 passes:
→ Phase 6: Release & Deployment
- Version numbering
- Changelog creation
- Final packaging
- Public release

If issues found:
→ Phase 5B: Bug fixes & retesting
- Fix identified issues
- Retest affected components
- Document workarounds

---

**Phase 5 Testing Framework Status:** Ready to Execute

**Estimated Duration:** 5-7 days (Windows-dependent)

**Last Updated:** Current session

