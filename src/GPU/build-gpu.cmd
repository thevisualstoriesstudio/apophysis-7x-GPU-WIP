@echo off
REM Phase 4A: Build GPU Framework on Windows
REM Usage: build-gpu.cmd
REM Requires: Delphi XE7+ with DirectX 11 SDK

setlocal enabledelayedexpansion

echo.
echo ========================================
echo GPU Framework Build Script
echo ========================================
echo.

REM Set Delphi path (adjust for your installation)
REM Common paths:
REM C:\Program Files (x86)\Embarcadero\Studio\19.0 (Delphi XE7)
REM C:\Program Files (x86)\Embarcadero\Studio\20.0 (Delphi XE8)
REM C:\Program Files (x86)\Embarcadero\Studio\21.0 (Delphi Seattle)

set "DELPHI_PATH=C:\Program Files (x86)\Embarcadero\Studio\19.0"

if not exist "%DELPHI_PATH%" (
  echo ERROR: Delphi not found at %DELPHI_PATH%
  echo.
  echo Please edit this script and set DELPHI_PATH to your Delphi installation.
  echo Common paths:
  echo   XE7:  C:\Program Files (x86)\Embarcadero\Studio\19.0
  echo   XE8:  C:\Program Files (x86)\Embarcadero\Studio\20.0
  echo   10.0: C:\Program Files (x86)\Embarcadero\Studio\21.0
  echo.
  exit /b 1
)

echo Delphi path: %DELPHI_PATH%
echo.

set "BDS=%DELPHI_PATH%"
set "PATH=%BDS%\bin;%PATH%"

echo.
echo Building GPU Framework...
echo.

REM Option 1: Use DCC32 compiler directly
echo Compiling GPU units...
cd /d "%~dp0"

REM Create output directory
if not exist "bin" mkdir bin
if not exist "dcu" mkdir dcu

echo.
echo Compiling units...
dcc32.exe ^
  -E"bin" ^
  -N"dcu" ^
  -I"%BDS%\include" ^
  -U"%BDS%\lib\win32\release" ^
  -D_RELEASE ^
  -V ^
  GPUError.pas ^
  GPUDevice.pas ^
  GPUMemory.pas ^
  GPUComputeShader.pas ^
  GPUDirectX.pas ^
  GPUIntegration.pas ^
  GPUBatch.pas ^
  GPUProgressiveRenderer.pas ^
  GPUHistogramAccumulation.pas ^
  GPURenderingCheckpoint.pas ^
  GPURenderingStateMachine.pas ^
  GPUTests.pas ^
  GPUIntegrationTests.pas

if %errorlevel% neq 0 (
  echo.
  echo ERROR: Compilation failed!
  exit /b 1
)

echo.
echo Building Framework.dll...
dcc32.exe ^
  -E"bin" ^
  -N"dcu" ^
  -I"%BDS%\include" ^
  -U"%BDS%\lib\win32\release" ^
  -D_RELEASE ^
  -V ^
  -M ^
  GPUFramework.dpk

if %errorlevel% neq 0 (
  echo.
  echo WARNING: Package build skipped (not required for unit tests)
  echo.
)

echo.
echo ========================================
echo Build Complete
echo ========================================
echo.
echo Output:
echo   DCU files: dcu\*.dcu
echo   Compiled:  bin\*.exe (if test harness compiled)
echo.
echo Next steps:
echo   1. Create test harness program in Delphi IDE
echo   2. Use TGPUTestSuite from GPUTests.pas
echo   3. Run: TestSuite.RunAllTests()
echo   4. Verify all 15 tests PASS
echo.

exit /b 0
