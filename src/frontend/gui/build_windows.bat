@echo off
setlocal EnableExtensions DisableDelayedExpansion
pushd "%~dp0" || exit /b 1

if not defined MSYS2_ROOT set "MSYS2_ROOT=%SystemDrive%\msys64"
if not exist "%MSYS2_ROOT%\usr\bin\bash.exe" (
    echo ERROR: MSYS2 not found. Set MSYS2_ROOT to its installation directory. 1>&2
    popd
    exit /b 1
)

set "MSYSTEM=UCRT64"
set "MSYS2_PATH_TYPE=inherit"
"%MSYS2_ROOT%\usr\bin\bash.exe" --noprofile --norc ./build_windows.sh %*
set "BUILD_RESULT=%ERRORLEVEL%"
popd
exit /b %BUILD_RESULT%
