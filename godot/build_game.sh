#!/bin/sh
# Builds the Windows and Mac games into builds/next/. GODOT=/path/to/godot sh build_game.sh   (from the godot folder)
# The import comes first and on its own: importing during an export has crashed Godot 4.7.2.
set -e
mkdir -p builds/next
touch builds/.gdignore
"$GODOT" --headless --path . --import </dev/null >/dev/null 2>&1 || "$GODOT" --headless --path . --import </dev/null >/dev/null 2>&1
"$GODOT" --headless --path . --export-release Windows "builds/next/Tumble Tails.exe" </dev/null >/dev/null 2>&1
"$GODOT" --headless --path . --export-release Mac "builds/next/Tumble Tails Mac.zip" </dev/null >/dev/null 2>&1
ls -la builds/next
