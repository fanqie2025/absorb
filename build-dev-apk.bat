@echo off
setlocal enabledelayedexpansion

REM ===========================================================================
REM  Absorb Dev — skip intro/outro build script
REM  ---------------------------------------------------------------------------
REM  Produces an installable "Absorb Dev" APK (com.barnabas.absorb.dev) that
REM  installs alongside the stable Absorb app.
REM
REM  WHY THIS SCRIPT EXISTS:
REM  The Flutter SDK refuses to start if bin\cache\flutter_tools.stamp does not
REM  match the SDK repo's current git HEAD. When it mismatches, EVERY flutter
REM  invocation recompiles flutter_tools.snapshot (~40 s) and never finishes
REM  cleanly. Step [1] below re-aligns the stamp so flutter boots normally.
REM ===========================================================================

set "JAVA_HOME=D:\dev\jdk-17.0.20.1+1"
set "ANDROID_HOME=D:\dev\android-sdk"
set "ANDROID_SDK_ROOT=D:\dev\android-sdk"
set "FLUTTER_ROOT=D:\dev\flutter"
set "PATH=%FLUTTER_ROOT%\bin;%JAVA_HOME%\bin;%PATH%"

cd /d "%~dp0"
set "LOG=%~dp0build-apk.log"
echo ==== build started %DATE% %TIME% ==== > "%LOG%"

echo [1/5] Aligning flutter_tools.stamp with SDK HEAD...
pushd "%FLUTTER_ROOT%"
set "REV="
for /f %%r in ('git rev-parse HEAD') do set "REV=%%r"
popd
if "%REV%"=="" (
  echo    ERROR: cannot read git HEAD in %FLUTTER_ROOT%
  echo    ERROR: cannot read git HEAD in %FLUTTER_ROOT% >> "%LOG%"
  goto fail
)
>"%FLUTTER_ROOT%\bin\cache\flutter_tools.stamp" echo "%REV%:"
REM Keep pubspec.lock newer than pubspec.yaml, the other rebuild trigger.
copy /b "%FLUTTER_ROOT%\packages\flutter_tools\pubspec.lock"+,, "%FLUTTER_ROOT%\packages\flutter_tools\pubspec.lock" >nul 2>&1
echo     stamp = "%REV%:"

echo [2/5] flutter --version...
call flutter --version >> "%LOG%" 2>&1
if errorlevel 1 (
  echo    FAILED. Dart could not start. See build-apk.log
  goto fail
)

echo [3/5] flutter pub get...
call flutter pub get >> "%LOG%" 2>&1
if errorlevel 1 (
  echo    FAILED at pub get.
  goto fail
)

echo [4/5] flutter gen-l10n  (regenerates lib\l10n\app_localizations*.dart)...
call flutter gen-l10n >> "%LOG%" 2>&1
if errorlevel 1 (
  echo    FAILED at gen-l10n.
  goto fail
)

echo [5/5] flutter build apk --flavor dev --release...
call flutter build apk --flavor dev --release >> "%LOG%" 2>&1
if errorlevel 1 (
  echo    FAILED at build apk.
  goto fail
)

echo.
echo ==== BUILD OK ====
echo APK:
dir /b /s "build\app\outputs\flutter-apk\*dev*.apk" 2>nul
echo.
echo Full log: %LOG%
exit /b 0

:fail
echo.
echo ==== BUILD FAILED ====
echo Last 40 lines of %LOG%:
echo ---------------------------------------------------------------
powershell -NoProfile -Command "Get-Content -Path '%LOG%' -Tail 40"
echo ---------------------------------------------------------------
exit /b 1
