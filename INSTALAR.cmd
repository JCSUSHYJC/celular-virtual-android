@echo off
title Instalar o celular virtual Android
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0_interno\instalar.ps1"
if errorlevel 1 (
  echo.
  echo A instalacao falhou. Consulte a mensagem acima e os logs indicados.
  pause
  exit /b 1
)
exit /b 0
