@echo off
rem Entry point only (double-click works). The real work is in piweb.sh, run by the bundled bash (mingit).
rem Kept ASCII-only: cmd reads .cmd files in the OEM code page.
set "KIT=%~dp0"
set "PATH=%KIT%mingit\usr\bin;%PATH%"
"%KIT%mingit\usr\bin\bash.exe" "%KIT:\=/%piweb.sh" %*
