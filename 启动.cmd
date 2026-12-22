@echo off
rem UpDownTool Kit launcher - UI messages default to Chinese.
rem Pass -Lang en for English, e.g.: tool.ps1 -Lang en
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tool.ps1" %*
pause