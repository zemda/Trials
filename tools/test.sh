#!/bin/sh
# Runs the headless test suite. Extra arguments go to the test runner, e.g.
#   tools/test.sh --filter=pathfinding
# Exit code is 0 when every check passed.

ROOT=$(cd "$(dirname "$0")/.." && pwd)

if [ ! -d "$ROOT/src/.godot" ]; then
	# The first import of a fresh checkout cannot resolve every UID yet; the second one is clean.
	"$ROOT/tools/godot.sh" --headless --import >/dev/null 2>&1
	"$ROOT/tools/godot.sh" --headless --import >/dev/null 2>&1
fi

exec "$ROOT/tools/godot.sh" --headless --fixed-fps 60 res://tests/test_runner.tscn -- "$@"
