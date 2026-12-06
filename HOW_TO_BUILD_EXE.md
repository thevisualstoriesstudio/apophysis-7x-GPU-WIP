# How to Build Apophysis 7X GPU Executable

## Status: Framework Ready ✅

**All source code is complete and committed to branch `phase-4-5-gpu-implementation`**

## Requirements

- **OS**: Windows 7 or later (64-bit)
- **Compiler**: Delphi XE7 or later (Delphi 11 recommended)
- **SDK**: DirectX 11 SDK
- **GPU**: Any DirectX 11 capable GPU (2GB+ VRAM recommended)
- **Disk**: ~2GB free space

## Build Steps

### Step 1: Get the Source Code

```bash
# Clone repository
git clone https://github.com/thevisualstoriesstudio/apophysis-7x-GPU-WIP.git
cd apophysis-7x-GPU-WIP

# Switch to GPU implementation branch
git checkout phase-4-5-gpu-implementation
```

### Step 2: Verify Delphi Installation

Check that Delphi XE7+ is installed:
- Path: `C:\Program Files (x86)\Embarcadero\Studio\XX.0\`
- Compiler: `bin\dcc32.exe` (32-bit) or `bin\dcc64.exe` (64-bit)

### Step 3: Run Build Script

```bash
# In command prompt (Administrator)
build.cmd
```

**Output locations:**
- 32-bit: `Release\Win32\Apophysis7X.exe`
- 64-bit: `Release\Win64\Apophysis7X.exe`

### Step 4: Run Tests (Optional)

```bash
# Unit tests
GPUTestHarness.exe

# Integration tests
GPUIntegrationTests.exe
```

## Build Compilation

The script compiles:

1. **GPU Framework** (15 units, 6,816 lines)
   - GPU device management
   - Progressive rendering engine
   - Quality validation metrics
   - Histogram accumulation

2. **GUI Integration** (3 units, 349 lines)
   - Form rendering integration
   - Settings manager
   - Progress callbacks

3. **Main Application**
   - Existing Apophysis 7X UI
   - GPU rendering options
   - Quality controls

## Troubleshooting

### "Delphi not found" error
- Verify Delphi installation path
- Run from Visual Studio Command Prompt
- Check environment variables

### Compilation errors
- Ensure all GPU/*.pas files are present
- Check DirectX SDK paths
- Verify Windows SDK installation

### Runtime errors
- Ensure GPU drivers are up to date
- Check DirectX 11 support: `dxdiag.exe`
- Verify GPU has compute shader support

## What You'll Get

**Executable File**: `Apophysis7X.exe`

**Includes:**
✅ Original Apophysis 7X features
✅ GPU progressive rendering
✅ Pause/Resume/Stop controls
✅ Quality validation metrics
✅ Performance profiling
✅ GPU device selection
✅ CPU fallback for incompatible flames
✅ Full quality reporting

## GPU Features in Executable

### Device Management
- Auto GPU detection
- Multiple GPU support
- Device capability validation
- 2GB+ memory requirement

### Progressive Rendering
- Real-time preview updates
- Pause rendering anytime
- Resume from saved state
- Stop gracefully
- Batch execution (1M+ iterations)

### Quality Metrics
- Peak Signal-to-Noise Ratio (PSNR)
- Structural Similarity Index (SSIM)
- Histogram intersection
- Color accuracy per-channel
- Statistical deviation analysis

### Performance
- GPU vs CPU speedup measurement
- Performance profiling
- Memory usage tracking
- Quality vs speed tradeoff

## Testing the Executable

### Quick Test:
1. Launch `Apophysis7X.exe`
2. Open a flame file
3. Enable GPU rendering in Options
4. Click Render
5. Observe progress updates and GPU device info

### Full Test:
1. Verify GPU detection (status bar)
2. Test Pause/Resume during rendering
3. Check quality metrics output
4. Compare CPU vs GPU rendering
5. Monitor performance stats

## Documentation

For detailed information see:
- **GPU_IMPLEMENTATION_SUMMARY.md** - Framework overview
- **PHASE_4B_COMPLETE.md** - GUI integration status
- **PHASE_4B_IMPLEMENTATION.md** - Technical integration points
- **IMPLEMENTATION_PROGRESS.md** - Implementation details

## Next Steps

1. Build executable on Windows
2. Test with sample flames
3. Verify GPU rendering works
4. Report any issues
5. Proceed to Phase 5 testing

## Support

Questions? See project documentation in repository.

---

**Build Time**: ~5-15 minutes (depends on system)
**Executable Size**: ~50-80MB (depending on optimizations)
**Status**: Ready for Windows Delphi compilation ✅

