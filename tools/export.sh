#!/usr/bin/env bash
# Builds release exports for Windows, macOS and Linux into build/.
# Needs Godot 4.5 on PATH (or GODOT=/path/to/godot) with export templates installed.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
mkdir -p build/windows build/macos build/linux
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --export-release "Windows Desktop" build/windows/PhantomProtocol.exe
"$GODOT" --headless --path . --export-release "macOS" build/macos/PhantomProtocol.zip
"$GODOT" --headless --path . --export-release "Linux" build/linux/PhantomProtocol.x86_64
ls -la build/*/
