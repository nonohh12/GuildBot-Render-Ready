#!/data/data/com.termux/files/usr/bin/bash
set -Eeuo pipefail

# ZX Guild Glory Bot - Termux setup
# Installs Python dependencies, moves the project out of shared storage,
# then starts main.py.

PROJECT_NAME="TZR"
SOURCE_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
TARGET_DIR="${HOME}/${PROJECT_NAME}"

if [[ "${1:-}" != "--home-copy-done" ]]; then
    case "$SOURCE_DIR" in
        /storage/*|/sdcard/*|/mnt/*)
            echo "[INFO] Shared storage detected."
            echo "[INFO] Copying project to Termux private home: ${TARGET_DIR}"
            mkdir -p "$TARGET_DIR"
            cp -a "$SOURCE_DIR/." "$TARGET_DIR/"
            cd "$TARGET_DIR"
            exec bash "$TARGET_DIR/setup.sh" --home-copy-done
            ;;
    esac
fi

cd "$SOURCE_DIR"

if ! command -v pkg >/dev/null 2>&1; then
    echo "[ERROR] This setup script is intended for Termux."
    echo "Open it inside Termux and run: bash setup.sh"
    exit 1
fi

echo
echo "========================================"
echo "       TZR DEVELOPER SETUP"
echo "========================================"
echo

echo "[1/3] Updating Termux packages..."
pkg update -y
pkg install -y python

if ! command -v python >/dev/null 2>&1; then
    echo "[ERROR] Python install/check failed."
    exit 1
fi

echo
echo "[2/3] Installing Python dependencies..."
python -m pip install --upgrade setuptools wheel
python -m pip install --prefer-binary aiohttp requests urllib3 httpx pycryptodome google-play-scraper protobuf-decoder colorama
python -m pip install --upgrade --force-reinstall "protobuf==7.35.1"

echo
echo "[3/3] Checking Python files..."
python -m py_compile main.py br_engine.py guest_generator.py homor_rudp.py

echo
echo "[SUCCESS] Setup completed. Starting main.py..."
echo "----------------------------------------"
exec python main.py
