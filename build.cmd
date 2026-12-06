@echo off

setlocal EnableDelayedExpansion

REM Check for RAD Studio 13 CE first (default location)
if exist "C:\Program Files\Embarcadero\Studio\23.0\bin\rsvars.bat" (
  call "C:\Program Files\Embarcadero\Studio\23.0\bin\rsvars.bat"
  if not errorlevel 1 goto found
)

REM Check 32-bit installation of RAD Studio 13 CE
if exist "C:\Program Files (x86)\Embarcadero\Studio\23.0\bin\rsvars.bat" (
  call "C:\Program Files (x86)\Embarcadero\Studio\23.0\bin\rsvars.bat"
  if not errorlevel 1 goto found
)

REM Check for Delphi 10.3
if exist "C:\Program Files (x86)\Embarcadero\Studio\20.0\bin\rsvars.bat" (
  call "C:\Program Files (x86)\Embarcadero\Studio\20.0\bin\rsvars.bat"
  if not errorlevel 1 goto found
)

REM Check for other Delphi versions
if exist "C:\Program Files (x86)\Embarcadero\Studio\19.0\bin\rsvars.bat" (
  call "C:\Program Files (x86)\Embarcadero\Studio\19.0\bin\rsvars.bat"
  if not errorlevel 1 goto found
)

echo.
echo ERROR: No Delphi or RAD Studio installation found!
echo.
echo Supported versions:
echo  - RAD Studio 13 CE (23.0)
echo  - Delphi 10.3 (20.0)
echo  - Delphi 10.2 (19.0)
echo.
echo Please install RAD Studio 13 CE from:
echo https://www.embarcadero.com/products/radstudio/ce-edition
echo.
goto cancel

:found
echo Compiler environment initialized successfully.

:build32
echo Building Win32 executable...
msbuild /nologo /t:rebuild /verbosity:quiet /p:Platform=Win32 /p:Configuration=Release src\Apophysis7X.dproj
if errorlevel 1 goto cancel

:build64
echo Building Win64 executable...
msbuild /nologo /t:rebuild /verbosity:quiet /p:Platform=Win64 /p:Configuration=Release src\Apophysis7X.dproj
if errorlevel 1 goto cancel

echo.
echo Build completed successfully!
echo.
echo Executables created:
echo   Win32: Release\Win32\Apophysis7X.exe
echo   Win64: Release\Win64\Apophysis7X.exe
echo.

goto done

:cancel
echo.
echo Build failed. Check the errors above.
echo.

:done