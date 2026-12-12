#!/bin/sh
# Runs Godot against src/ for automated work (tests, captures, headless tools).
#
# - TRIALS_OFFLINE=1 keeps the game away from the Talo backend (see src/core/run_env.gd).
# - HOME is redirected so user:// (saved times, settings, Talo credentials) is a
#   throwaway folder inside the checkout, not the player's real one.
# - The Dummy audio driver keeps every run silent, windows included.
#
# Usage:
#   tools/godot.sh --headless --import                 # build the .godot cache (once per checkout)
#   tools/godot.sh --headless --fixed-fps 60 res://tests/test_runner.tscn -- --filter=pathfinding
#
# Override the engine binary with GODOT=/path/to/Godot.

ROOT=$(cd "$(dirname "$0")/.." && pwd)
GODOT=${GODOT:-"/Applications/Godot 4.8.app/Contents/MacOS/Godot"}

if [ ! -x "$GODOT" ]; then
	echo "Godot binary not found at: $GODOT (set GODOT=...)" >&2
	exit 127
fi

export TRIALS_OFFLINE=1
export HOME="$ROOT/.test_home"
mkdir -p "$HOME"

exec "$GODOT" --audio-driver Dummy --path "$ROOT/src" "$@"
