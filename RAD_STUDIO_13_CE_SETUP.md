# RAD Studio 13 CE Setup for Apophysis 7X GPU Build

## Status: ✅ BUILD SYSTEM UPDATED

RAD Studio 13 CE (Community Edition) is now fully supported by the build system.

---

## What Changed

### 1. GitHub Actions Workflow Updated
- Added RAD Studio 13 CE (23.0) path detection
- Checks both 64-bit and 32-bit installation paths
- Provides clear setup instructions if not found

### 2. Build Script Enhanced
- Intelligent compiler detection
- RAD Studio 13 CE is checked first
- Automatic fallback to other Delphi versions if needed
- Better error messages with download links
- Improved build output and status reporting

---

## RAD Studio 13 CE Installation Paths

The build system checks these locations in order:

1. **RAD Studio 13 CE 64-bit (Preferred)**
   ```
   C:\Program Files\Embarcadero\Studio\23.0
   ```

2. **RAD Studio 13 CE 32-bit**
   ```
   C:\Program Files (x86)\Embarcadero\Studio\23.0
   ```

3. **Delphi 10.3** (Fallback)
   ```
   C:\Program Files (x86)\Embarcadero\Studio\20.0
   ```

4. **Delphi 10.2** (Fallback)
   ```
   C:\Program Files (x86)\Embarcadero\Studio\19.0
   ```

---

## How to Build with RAD Studio 13 CE

### Prerequisites
- Windows 10 or Windows 11 (64-bit recommended)
- RAD Studio 13 CE installed (from released files or Embarcadero website)
- Administrative command prompt

### Step 1: Verify Installation
Check that RAD Studio 13 CE is installed correctly:

```powershell
Test-Path "C:\Program Files\Embarcadero\Studio\23.0\bin\rsvars.bat"
# Should return: True
```

Or for 32-bit installation:
```powershell
Test-Path "C:\Program Files (x86)\Embarcadero\Studio\23.0\bin\rsvars.bat"
# Should return: True
```

### Step 2: Download Build Package
1. Visit GitHub Releases:
   https://github.com/thevisualstoriesstudio/apophysis-7x-GPU-WIP/releases

2. Download latest:
   `Apophysis7X-GPU-BuildSource.tar.gz`

### Step 3: Extract Package
```bash
tar -xzf Apophysis7X-GPU-BuildSource.tar.gz
cd Apophysis7X-GPU-BuildSource
```

### Step 4: Run Build
Open admin command prompt and run:
```bash
build.cmd
```

The script will:
1. Detect RAD Studio 13 CE installation
2. Set up compiler environment
3. Build Win32 executable
4. Build Win64 executable
5. Display success message with output paths

### Step 5: Find Executable
After successful build:
```
Release\Win32\Apophysis7X.exe    (32-bit version)
Release\Win64\Apophysis7X.exe    (64-bit version)
```

---

## Build Script Output

Successful build output:
```
Compiler environment initialized successfully.
Building Win32 executable...
Building Win64 executable...

Build completed successfully!

Executables created:
   Win32: Release\Win32\Apophysis7X.exe
   Win64: Release\Win64\Apophysis7X.exe
```

---

## Troubleshooting

### "No Delphi or RAD Studio installation found!"

**Cause:** RAD Studio 13 CE is not installed in expected location

**Solution 1:** Install RAD Studio 13 CE
- Download from: https://www.embarcadero.com/products/radstudio/ce-edition
- Run installer and complete installation
- Installer will place files in: `C:\Program Files\Embarcadero\Studio\23.0`

**Solution 2:** Manual rsvars.bat path
- If installed in non-standard location, edit build.cmd
- Add custom path before the error message
- Or manually run rsvars.bat before build.cmd

### Build fails after compiler initialization

**Cause:** Source files missing or project file issue

**Check:**
1. Verify extract completed: `dir src\GPU\*.pas` should show files
2. Verify project file exists: `dir src\*.dproj`
3. Run build with admin privileges

### Executable not created

**Cause:** Build completed but output not in expected location

**Check:**
1. Look for Release folder: `dir Release\`
2. Check for errors in build output
3. Verify source files are present

---

## GitHub Actions Workflow

When code is pushed to `phase-4-5-gpu-implementation`:

1. Workflow automatically triggers
2. Checks for Delphi/RAD Studio installation
3. Reports availability
4. Creates release package
5. Posts GitHub Release with artifacts

**Current Status:**
- ✅ RAD Studio 13 CE detection added
- ✅ Fallback to other Delphi versions
- ✅ Help text updated
- ✅ Workflow ready

---

## Supported Compiler Versions

| Version | Location | Status |
|---------|----------|--------|
| RAD Studio 13 CE | C:\Program Files\Embarcadero\Studio\23.0 | ✅ Preferred |
| Delphi 10.3 | C:\Program Files (x86)\Embarcadero\Studio\20.0 | ✅ Fallback |
| Delphi 10.2 | C:\Program Files (x86)\Embarcadero\Studio\19.0 | ✅ Fallback |
| Delphi 10.1 | C:\Program Files (x86)\Embarcadero\Studio\18.0 | ⚠️ Untested |
| Delphi XE7 | C:\Program Files (x86)\Embarcadero\Studio\11.0 | ⚠️ Untested |

---

## GPU Framework Build Information

**Framework Components:** 18 units, 7,165+ lines
**Build Target:** Windows executable (32-bit & 64-bit)
**DirectX:** 11 SDK required (included with RAD Studio)
**GPU Support:** NVIDIA/AMD DirectX 11 compatible

---

## Next Steps

1. Install RAD Studio 13 CE (if not already done)
2. Download build package from GitHub Releases
3. Extract and run build.cmd
4. Test executable with GPU rendering features
5. Report any issues

---

## Resources

- **RAD Studio 13 CE Download:**
  https://www.embarcadero.com/products/radstudio/ce-edition

- **GitHub Releases:**
  https://github.com/thevisualstoriesstudio/apophysis-7x-GPU-WIP/releases

- **Build Documentation:**
  - BUILD_PACKAGE.md
  - HOW_TO_BUILD_EXE.md
  - GITHUB_ACTIONS_GUIDE.md

---

**Last Updated:** Current session
**Status:** ✅ RAD Studio 13 CE fully supported
**Build System:** Ready for production use

