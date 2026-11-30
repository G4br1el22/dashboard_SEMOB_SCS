@echo off
rem Prepara o projeto nesta maquina. Detalhes em scripts\instalar.ps1.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\instalar.ps1" %*
set "codigo=%errorlevel%"
pause
exit /b %codigo%
