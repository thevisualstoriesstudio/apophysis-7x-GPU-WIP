# Build & Compile Guide - Ready for Windows Compilation

**Status**: ✅ Code fixes committed to GitHub. Ready for local Windows build.

---

## Quick Start (Windows + RAD Studio 13 CE)

### Step 1: Sync Your Repository
```batch
cd C:\Projects\apophysis-7x-GPU-WIP
git pull origin phase-4-5-gpu-implementation
```

**Expected output**: 
```
Already up to date.
OR
Updating xxx..yyy
1 file changed, 8 insertions(+)
```

### Step 2: Open Project in RAD Studio
1. Launch RAD Studio 13 Community Edition
2. File → Open Project
3. Navigate to: `src\Apophysis7X.dproj`
4. Click Open

### Step 3: Clean Build
```
Project → Clean All       (clears cached compilation)
Project → Build All       (full rebuild, Debug mode)
```

Expected time: 1-3 minutes

---

## Success Indicators

### ✅ Compilation Success
```
[DCC64 finished] Compile time: XX:XX
Build completed successfully
```

Executables created:
- `Release\Win32\Apophysis7X.exe` (~18 MB)
- `Release\Win64\Apophysis7X.exe` (~18 MB)

### ⚠️ Compilation Error
If you see:
```
[dcc64 Error] SomeFile.pas(999): E9999 Error description
```

**What to do:**
1. Copy the full error message
2. Report error to support
3. I will immediately fix and push
4. You pull and retry

---

## What Was Fixed

**File**: `src/System/sdStringTable.pas`

**Issue**: Case-sensitivity in Delphi
- Declared field: `FByID` (uppercase D)
- Accessed as: `FById` (lowercase d) in 7 places
- Delphi treats these as different identifiers → E2003 error

**Fixed lines**:
- Line 265: `FById.Add()` → `FByID.Add()`
- Line 281: `FById[Index]` → `FByID[Index]`
- Line 308: `FById.Delete()` → `FByID.Delete()`
- Line 321: `FById[ByIdIndex]` → `FByID[ByIdIndex]`
- Line 367: `FById[Index]` → `FByID[Index]`
- Line 379: `FById.Count` → `FByID.Count`
- Line 422: `FById[ByIdIndex]` → `FByID[ByIdIndex]`

**Commit**: `f84d469` - "Fix: Resolve undeclared identifier FID in sdStringTable.pas"

---

## Project Structure

```
src/
├── Apophysis7X.dpr              (main program file)
├── Apophysis7X.dproj            (project configuration)
├── System/
│   └── sdStringTable.pas         (FIXED - case sensitivity)
├── Rendering/
│   ├── RenderingCommon.pas
│   ├── RenderingInterface.pas
│   ├── ImageMaker.pas
│   └── ...
├── GPU/                          (18 GPU framework units)
│   ├── GPUCommon.pas
│   ├── GPUDeviceManager.pas
│   ├── GPUMemoryManager.pas
│   ├── GPUComputeShader.pas
│   ├── GPURenderingPipeline.pas
│   └── ...
└── ...

Release/
├── Win32/
│   └── Apophysis7X.exe          (32-bit executable)
└── Win64/
    └── Apophysis7X.exe          (64-bit executable)
```

---

## Troubleshooting

### Error: "Unit 'GPUError' not found"
- Verify `src/GPU/` folder exists
- Verify `.\GPU` is in RAD Studio Project Options → Directories → Search Path
- Try: Project → Clean All → Build All

### Error: "Undeclared identifier 'FID'"
- Run `git pull origin phase-4-5-gpu-implementation`
- Verify line 72 in sdStringTable.pas shows: `FByID: TsdRefStringList;`
- Verify no other mixed-case FById/FByID usage exists
- Try: Project → Clean All → Build All

### Error: "Could not compile used unit"
- Check full error message for the actual unit name
- Verify that unit's .pas file exists in src/
- Verify unit declarations (first line should be `unit SomeName;`)
- Try: Project → Clean All → Build All

---

## Next Phase: Automated Builds (GitHub Actions)

After successful local build, the GitHub workflow will:
1. Auto-build on every push
2. Create Release builds (not Debug)
3. Publish as artifacts

**Note**: Current workflow requires manual Delphi setup. See:
- `.github/workflows/build-delphi.yml`
- `docs/RADStudio13CE_Setup_Guide.md`

---

## Expected Compilation Time

| Phase | Duration |
|-------|----------|
| Parse/Analysis | 15-30s |
| Compilation | 1-2 min |
| Linking | 10-20s |
| **Total** | **~2-3 min** |

---

## Final Verification

Once build completes:

```batch
Release\Win64\Apophysis7X.exe
```

Should launch Apophysis with GPU framework integrated.

**GPU rendering features**:
- Progressive rendering batches
- Pause/Resume/Stop controls
- GPU memory management
- Fallback to CPU for unsupported variations

---

## Support

**Compilation succeeds?** 
→ Report: Ready for feature testing

**Compilation fails?**
→ Copy error message + supply to support

**Expected build artifacts**:
→ Both `Release\Win32\Apophysis7X.exe` and `Release\Win64\Apophysis7X.exe`
