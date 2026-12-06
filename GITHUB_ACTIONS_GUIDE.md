# GitHub Actions Automated Build Guide

## Workflow: build-release.yml

Automatically creates release package when code is pushed to `phase-4-5-gpu-implementation` branch.

### How It Works

1. **Trigger:** Push to `phase-4-5-gpu-implementation` branch
2. **Windows Check:** Verifies Delphi installation on runner
3. **Package Creation:** Creates source archive with build script
4. **GitHub Release:** Posts release with downloadable artifacts
5. **Status Report:** Generates build completion information

### Artifacts Generated

**GitHub Releases** automatically contain:

1. **Apophysis7X-GPU-BuildSource.tar.gz**
   - Complete source code
   - GPU framework (15 units)
   - GUI integration (3 units)
   - Build script (build.cmd)
   - Full documentation
   - Ready for Windows compilation

2. **BUILD_REPORT.md**
   - Framework components summary
   - Build steps
   - Package contents
   - Next steps

3. **build-info.json**
   - Timestamp
   - Branch information
   - Commit SHA
   - Build status

### Accessing Releases

1. Go to GitHub repository
2. Click **Releases** tab
3. Download **Apophysis7X-GPU-BuildSource.tar.gz**

### Building on Windows

**On Windows with Delphi XE7+:**

```bash
# 1. Extract package
tar -xzf Apophysis7X-GPU-BuildSource.tar.gz
cd Apophysis7X-GPU-BuildSource

# 2. Run build (admin command prompt)
build.cmd

# 3. Find executable
Release\Win32\Apophysis7X.exe
OR
Release\Win64\Apophysis7X.exe
```

### Build Time

- **Compilation:** 5-15 minutes
- **Executable Size:** 50-80MB

### Workflow Jobs

**1. setup-windows-delphi**
- Checks for Delphi compiler
- Saves build metadata
- Uploads build info artifact

**2. create-release-package**
- Creates source archive
- Includes build script
- Copies documentation
- Generates build report

**3. create-github-release**
- Creates GitHub Release
- Uploads artifacts
- Provides download links

**4. final-status**
- Generates completion report
- Summarizes framework status
- Provides next steps

### Manual Workflow Trigger

Use GitHub UI to manually trigger:

1. Go to **Actions** tab
2. Click **Build Release Executable**
3. Click **Run workflow**
4. Click **Run workflow** again
5. Wait for completion

Workflow will execute and create release.

### Workflow Status

Check workflow status:
1. Click **Actions** tab in GitHub
2. See **Build Release Executable** workflow runs
3. Click run to see detailed logs

### Workflow Logs

Each job logs its status:

- **setup-windows-delphi:**
  - Shows Delphi installation paths found
  - Reports compiler availability
  
- **create-release-package:**
  - Shows files copied
  - Reports archive creation
  - Shows final artifact size
  
- **create-github-release:**
  - Shows release creation
  - Lists uploaded artifacts
  - Provides download URLs

### No Delphi on Runner

GitHub-hosted runners don't include Delphi.

**Solution:** Download source package and build locally on Windows with Delphi.

### Automation Benefits

✅ **Automatic Packaging** - Every push creates ready-to-build package  
✅ **Version Tracking** - Each build numbered (v1, v2, etc.)  
✅ **Build History** - All builds available in Releases  
✅ **Easy Distribution** - Single downloadable archive  
✅ **Documentation** - Build report included  
✅ **Quick Access** - GitHub Release page shows latest  

### Download Latest Build

**Direct URL:**
```
https://github.com/thevisualstoriesstudio/apophysis-7x-GPU-WIP/releases
```

Download `Apophysis7X-GPU-BuildSource.tar.gz` from latest release.

### Next: Windows Build

1. Download source package from GitHub Release
2. Extract on Windows machine
3. Run build.cmd
4. Test Apophysis7X.exe
5. Report results

---

**Workflow Status:** ✅ Active and Ready

**Branch:** phase-4-5-gpu-implementation

**Latest Artifacts:** Available in GitHub Releases

