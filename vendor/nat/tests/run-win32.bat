@echo off
setlocal EnableExtensions DisableDelayedExpansion
for %%A in (enabled disabled) do (
    echo Assertions: %%A
    call "%~dp0..\build-win32.bat" -XNAT_ASSERTIONS=%%A
    if errorlevel 1 exit /b 1
    for %%T in (test_checkboxes test_selectors test_tables test_table_cells test_menus test_styles test_win32_updates test_win32_selectors) do (
        "%~dp0..\bin\win32\%%T.exe"
        if errorlevel 1 exit /b 1
        echo PASS: %%T
    )
)
exit /b 0
