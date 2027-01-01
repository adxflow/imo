@echo off
setlocal EnableExtensions DisableDelayedExpansion
pushd "%~dp0" || exit /b 1

rem Direct Win32: same toolchain selection as vendor/nat/build-win32.bat.
if not defined MSYS2_ROOT set "MSYS2_ROOT=%SystemDrive%\msys64"
if not defined NAT_TOOLCHAIN if exist "%USERPROFILE%\immobilienverwaltung\obj\buildtools\win\ucrt64\bin\gprbuild.exe" set "NAT_TOOLCHAIN=%USERPROFILE%\immobilienverwaltung\obj\buildtools\win\ucrt64\bin"
if exist "%MSYS2_ROOT%\ucrt64\bin" set "PATH=%MSYS2_ROOT%\ucrt64\bin;%PATH%"
if defined NAT_TOOLCHAIN set "PATH=%NAT_TOOLCHAIN%;%PATH%"

where gprbuild.exe >nul 2>nul
if errorlevel 1 (
    echo ERROR: GPRbuild not found. Set NAT_TOOLCHAIN to its bin directory. 1>&2
    popd
    exit /b 1
)

rem Keep the console visible for the first native GUI trials.
gprbuild -f -p -P gui.gpr -XNAT_BACKEND=win32 %* -XNAT_DATABASE_BACKEND=sqlite
set "BUILD_RESULT=%ERRORLEVEL%"
popd
exit /b %BUILD_RESULT%
