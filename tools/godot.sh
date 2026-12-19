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

case " $* " in
	*" --headless "*) exec "$GODOT" --audio-driver Dummy --path "$ROOT/src" "$@" ;;
esac
if [ "$(uname)" != Darwin ] || ! command -v lsappinfo >/dev/null 2>&1; then
	exec "$GODOT" --audio-driver Dummy --path "$ROOT/src" "$@"
fi

# a windowed run opens off screen and gives focus back, godot activates itself on launch
front_pid() { lsappinfo info -only pid "$(lsappinfo front)" | grep -o '[0-9][0-9]*' | head -1; }
PREV=$(lsappinfo info -only bundlepath "$(lsappinfo front)" | grep -o '/.*\.app' | head -1)
"$GODOT" --audio-driver Dummy --path "$ROOT/src" --position 6000,4000 "$@" &
PID=$!
trap 'kill $PID 2>/dev/null' INT TERM
i=0
while [ $i -lt 120 ] && kill -0 $PID 2>/dev/null; do
	if [ -n "$PREV" ] && [ "$(front_pid)" = "$PID" ]; then
		open -a "$PREV"
	fi
	sleep 0.05
	i=$((i + 1))
done
wait $PID
