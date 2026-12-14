@echo off
title TZR PAPA - Local Dashboard
cd /d "%~dp0"
echo Installing dependencies (first time only)...
python -m pip install --upgrade pip >nul 2>&1
python -m pip install aiohttp requests urllib3 httpx pycryptodome google-play-scraper protobuf-decoder colorama protobuf
set HOST=127.0.0.1
set PORT=20000
echo.
echo ===============================================
echo  Dashboard: http://localhost:20000/dashboard
echo ===============================================
echo.
python main.py
pause
