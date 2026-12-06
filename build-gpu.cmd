@echo off
REM Phase 4: GPU Component Compilation Script
REM Apophysis 7X – Progressive GPU Rendering
REM
REM This script compiles GPU components for Phase 4 testing
REM Usage: build-gpu.cmd [release|debug]

setlocal enabledelayedexpansion
color 0A

echo.
echo ═══════════════════════════════════════════════════════════════════
echo            Phase 4: GPU Component Build Script
echo            Apophysis 7X – Progressive GPU Rendering
echo ═══════════════════════════════════════════════════════════════════
echo.

REM Configuration
set "BUILD_CONFIG=%1"
if "!BUILD_CONFIG!"=="" set "BUILD_CONFIG=release"

set "PROJECT_DIR=%~dp0"
set "GPU_DIR=!PROJECT_DIR!src\GPU"
set "OUTPUT_DIR=!PROJECT_DIR!bin\!BUILD_CONFIG!"
set "BUILD_LOG=!PROJECT_DIR!build_gpu_!BUILD_CONFIG!.log"

echo Build Configuration: !BUILD_CONFIG!
echo Project Directory: !PROJECT_DIR!
echo GPU Source: !GPU_DIR!
echo Output Directory: !OUTPUT_DIR!
echo.

REM Find Delphi Compiler
echo Locating Delphi compiler...

set "FOUND_DELPHI=0"
set "DELPHI_VERSION="
set "DELPHI_BIN="

REM Check for Delphi installations in order of preference
for /d %%D in ("C:\Program Files\Embarcadero\Studio\*" "C:\Program Files (x86)\Embarcadero\Studio\*" "C:\Program Files\RAD Studio\*") do (
  if exist "%%D\bin\dcc*.exe" (
    set "FOUND_DELPHI=1"
    set "DELPHI_BIN=%%D\bin"
  )
)

if "!FOUND_DELPHI!"=="0" (
  echo.
  echo ✗ Error: Delphi compiler not found
  echo.
  echo Delphi XE7 or later must be installed at one of:
  echo   - C:\Program Files\Embarcadero\Studio\XX.0\bin\dcc.exe
  echo   - C:\Program Files (x86)\Embarcadero\Studio\XX.0\bin\dcc.exe
  echo   - C:\Program Files\RAD Studio\XX.0\bin\dcc.exe
  echo.
  echo Solution:
  echo   1. Download Delphi Community Edition (free):
  echo      https://www.embarcadero.com/products/delphi/starter-edition
  echo.
  echo   2. Install Delphi XE7 or later
  echo.
  echo   3. Run this script again after installation
  echo.
  exit /b 1
)

echo ✓ Delphi compiler found at: !DELPHI_BIN!
echo.

REM Verify GPU units
echo Verifying GPU unit files...

if not exist "!GPU_DIR!" (
  echo ✗ Error: GPU source directory not found: !GPU_DIR!
  exit /b 1
)

set "MISSING_FILES=0"
set "FOUND_FILES=0"

for %%F in (
  GPUError.pas
  GPUDevice.pas
  GPUMemory.pas
  GPUComputeShader.pas
  GPUIntegration.pas
  GPUTests.pas
  GPUBatch.pas
  GPUProgressiveRenderer.pas
  GPUHistogramAccumulation.pas
  GPURenderingCheckpoint.pas
  GPURenderingStateMachine.pas
  GPUIntegrationTests.pas
) do (
  if exist "!GPU_DIR!\%%F" (
    echo ✓ %%F
    set /a FOUND_FILES+=1
  ) else (
    echo ✗ Missing: %%F
    set /a MISSING_FILES+=1
  )
)

echo.
echo Found: !FOUND_FILES!/12 GPU units
if "!MISSING_FILES!"=="0" (
  echo ✓ All GPU units present
  echo.
) else (
  echo ✗ Error: !MISSING_FILES! GPU units missing
  exit /b 1
)

REM Create output directory
if not exist "!OUTPUT_DIR!" (
  mkdir "!OUTPUT_DIR!"
  echo Created output directory: !OUTPUT_DIR!
)

REM Verify GPUComponentTester.dpr
if not exist "!PROJECT_DIR!GPUComponentTester.dpr" (
  echo ✗ Error: GPUComponentTester.dpr not found
  exit /b 1
)

echo ✓ Test executable project found: GPUComponentTester.dpr
echo.

REM Set Delphi compiler path
set "DELPHI_COMPILER=!DELPHI_BIN!\dcc.exe"
if not exist "!DELPHI_COMPILER!" (
  set "DELPHI_COMPILER=!DELPHI_BIN!\dcc64.exe"
)

if not exist "!DELPHI_COMPILER!" (
  echo ✗ Error: Delphi compiler executable not found
  echo   Checked: !DELPHI_BIN!\dcc.exe
  echo   Checked: !DELPHI_BIN!\dcc64.exe
  exit /b 1
)

echo Delphi Compiler: !DELPHI_COMPILER!
echo.

REM Build GPU test executable
echo ═══════════════════════════════════════════════════════════════════
echo Building Phase 4 GPU Component Test Executable
echo ═══════════════════════════════════════════════════════════════════
echo.

echo Command: !DELPHI_COMPILER! -U"!GPU_DIR!" -E"!OUTPUT_DIR!" GPUComponentTester.dpr
echo.

!DELPHI_COMPILER! -U"!GPU_DIR!" -E"!OUTPUT_DIR!" GPUComponentTester.dpr > "!BUILD_LOG!" 2>&1

set "BUILD_EXIT=%errorlevel%"

if "!BUILD_EXIT!"=="0" (
  echo ✓ Compilation successful
  echo.
  echo Output: !OUTPUT_DIR!\GPUComponentTester.exe
  echo Log: !BUILD_LOG!
  echo.
  echo ═══════════════════════════════════════════════════════════════════
  echo Build Status: ✓ SUCCESS
  echo ═══════════════════════════════════════════════════════════════════
  echo.
  echo Next Steps:
  echo   1. Run test executable: !OUTPUT_DIR!\GPUComponentTester.exe
  echo   2. Expected: 15/15 tests PASS
  echo   3. Review GPU device capabilities
  echo   4. Proceed to Phase 4 testing
  echo.
  exit /b 0
) else (
  echo ✗ Compilation failed with exit code: !BUILD_EXIT!
  echo.
  echo Build log (last 20 lines):
  type "!BUILD_LOG!"
  echo.
  echo Troubleshooting:
  echo   1. Check all GPU units exist: src\GPU\*.pas
  echo   2. Verify file encoding is UTF-8
  echo   3. Check Delphi compiler version (XE7+)
  echo   4. See build log for details: !BUILD_LOG!
  echo.
  exit /b !BUILD_EXIT!
)
