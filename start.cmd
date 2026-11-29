@echo off
title KBClean - serveur local (port 3000)
cd /d "%~dp0"
start "" http://localhost:3000
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0server.ps1" -Port 3000
pause
