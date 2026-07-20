@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\install-paimon-starlight-skin.ps1" %*
if errorlevel 1 (
  echo.
  echo Installation failed. Review the error above.
  pause
)
endlocal
