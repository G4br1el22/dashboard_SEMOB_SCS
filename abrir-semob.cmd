@echo off
rem Sobe a API e abre o painel no navegador. Detalhes em scripts\abrir-semob.ps1.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\abrir-semob.ps1" %*
if errorlevel 1 (
    pause
    exit /b 1
)
