@echo off
setlocal EnableExtensions DisableDelayedExpansion
for %%A in (enabled disabled) do (
    echo Assertions: %%A
    call "%~dp0..\..\build-win32.bat" -XNAT_ASSERTIONS=%%A
    if errorlevel 1 exit /b 1
    for %%T in (test_win32_preview test_lifetime test_ownership test_exceptions test_finalization test_stress test_layout test_labels test_styles test_entries test_checkboxes test_selectors test_table_cells test_tables test_menus test_win32_updates test_win32_minimum_sizes test_win32_selectors test_backend_contract test_conformance test_dialogs test_native_queue test_win32_tabs test_win32_dialogs) do (
        "%~dp0..\..\bin\win32\%%T.exe"
        if errorlevel 1 exit /b 1
        echo PASS: %%T
    )
)
echo Run bin\win32\test_native_events.exe for interactive native event tests.
echo Run bin\win32\tabs.exe and bin\win32\dialogs.exe for interactive tabs and file, directory and modal dialog checks.
exit /b 0
