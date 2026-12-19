#!/bin/sh
# Godot against src/ with offline backend, throwaway HOME (TRIALS_TEST_HOME to override) and silent audio
# tools/godot.sh --headless --import
# tools/godot.sh --headless --fixed-fps 60 res://tests/test_runner.tscn -- --filter=pathfinding
# Override the engine binary with GODOT=/path/to/Godot (or GODOT=godot on Linux).

ROOT=$(cd "$(dirname "$0")/.." && pwd)
MACOS_GODOT="/Applications/Godot 4.8.app/Contents/MacOS/Godot"

if [ -z "${GODOT:-}" ]; then
	if [ -x "$MACOS_GODOT" ]; then
		GODOT="$MACOS_GODOT"
	elif command -v godot >/dev/null 2>&1; then
		GODOT=$(command -v godot)
	else
		GODOT="$MACOS_GODOT"
	fi
fi

if ! command -v "$GODOT" >/dev/null 2>&1; then
	echo "Godot binary not found at: $GODOT (set GODOT=...)" >&2
	exit 127
fi

export TRIALS_OFFLINE=1
export HOME="${TRIALS_TEST_HOME:-$ROOT/.test_home}"
export XDG_DATA_HOME="$HOME/.local/share"
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_CACHE_HOME="$HOME/.cache"
mkdir -p "$HOME" "$XDG_DATA_HOME" "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"

exec "$GODOT" --audio-driver Dummy --path "$ROOT/src" "$@"
