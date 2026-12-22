@echo off
title Abrir o celular virtual Android
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0_interno\abrir.ps1"
if errorlevel 1 (
  pause
  exit /b 1
)
exit /b 0
