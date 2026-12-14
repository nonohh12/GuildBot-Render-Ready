#!/usr/bin/env bash
# Run the bot on your PC (Linux / macOS) with the dashboard on localhost
cd "$(dirname "$0")"
python3 -m pip install --upgrade pip >/dev/null 2>&1
python3 -m pip install aiohttp requests urllib3 httpx pycryptodome google-play-scraper protobuf-decoder colorama protobuf
export HOST=127.0.0.1
export PORT=20000
echo "Dashboard: http://localhost:20000/dashboard"
exec python3 main.py
