@echo off
setlocal EnableExtensions DisableDelayedExpansion
pushd "%~dp0" || exit /b 1

where gprbuild.exe >nul 2>nul
if errorlevel 1 (
    echo ERROR: GNAT and GPRbuild must be available on PATH. 1>&2
    goto fail
)

rem Use supplied flags or obtain them from the Windows wxWidgets installation.
if defined NAT_WX_CXXFLAGS if defined NAT_WX_LIBS goto build

where wx-config >nul 2>nul
if not errorlevel 1 (
    if not defined NAT_WX_CXXFLAGS for /f "delims=" %%F in ('wx-config --cxxflags 2^>nul') do set "NAT_WX_CXXFLAGS=%%F"
    if not defined NAT_WX_LIBS for /f "delims=" %%F in ('wx-config --libs 2^>nul') do set "NAT_WX_LIBS=%%F"
)

rem In an activated MSYS2 MinGW/UCRT environment wx-config may be a shell script.
if defined NAT_WX_CXXFLAGS if defined NAT_WX_LIBS goto build
if defined MSYSTEM (
    where bash.exe >nul 2>nul
    if not errorlevel 1 (
        if not defined NAT_WX_CXXFLAGS for /f "delims=" %%F in ('bash.exe -c "wx-config --cxxflags" 2^>nul') do set "NAT_WX_CXXFLAGS=%%F"
        if not defined NAT_WX_LIBS for /f "delims=" %%F in ('bash.exe -c "wx-config --libs" 2^>nul') do set "NAT_WX_LIBS=%%F"
    )
)

if not defined NAT_WX_CXXFLAGS goto config_error
if not defined NAT_WX_LIBS goto config_error

:build
gprbuild -f -p -P gui.gpr -XNAT_BACKEND=wxwidgets %*
set "BUILD_RESULT=%ERRORLEVEL%"
popd
exit /b %BUILD_RESULT%

:config_error
echo ERROR: Windows wxWidgets compiler or linker flags are missing. 1>&2
echo Make wx-config available or set NAT_WX_CXXFLAGS and NAT_WX_LIBS. 1>&2
:fail
popd
exit /b 1
