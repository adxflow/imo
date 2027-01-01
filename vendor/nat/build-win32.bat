@echo off
setlocal EnableExtensions DisableDelayedExpansion
pushd "%~dp0" || exit /b 1

rem Discover the native Ada toolchain through MSYS2, NAT_TOOLCHAIN or PATH.
if not defined MSYS2_ROOT set "MSYS2_ROOT=%SystemDrive%\msys64"
if exist "%MSYS2_ROOT%\ucrt64\bin" set "PATH=%MSYS2_ROOT%\ucrt64\bin;%PATH%"
if defined NAT_TOOLCHAIN set "PATH=%NAT_TOOLCHAIN%;%PATH%"

where gprbuild.exe >nul 2>nul
if errorlevel 1 (
    echo ERROR: GPRbuild not found. Set NAT_TOOLCHAIN to its bin directory. 1>&2
    popd
    exit /b 1
)

gprbuild -f -p -P nat_gui.gpr -XNAT_BACKEND=win32 %*
set "BUILD_RESULT=%ERRORLEVEL%"
popd
exit /b %BUILD_RESULT%
