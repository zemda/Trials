#!/bin/sh
# Runs the headless test suite. Extra arguments go to the test runner, e.g.
#   tools/test.sh --filter=pathfinding
# Exit code is 0 when every check passed, 1 when a check failed, 2 when the run
# died before its summary and 3 when the log holds a script or shader error.

ROOT=$(cd "$(dirname "$0")/.." && pwd)

# A headless run does not refresh the class cache, so scripts that arrived with a
# merge would fail to parse: import again whenever the set of scripts changed.
STAMP="$ROOT/src/.godot/.test_scripts"
SCRIPTS=$(cd "$ROOT/src" && find . -name "*.gd" -not -path "./.godot/*" | sort | cksum)
if [ "$(cat "$STAMP" 2>/dev/null)" != "$SCRIPTS" ]; then
	# The first import of a fresh checkout cannot resolve every UID yet; the second one is clean.
	"$ROOT/tools/godot.sh" --headless --import >/dev/null 2>&1
	"$ROOT/tools/godot.sh" --headless --import >/dev/null 2>&1
	echo "$SCRIPTS" > "$STAMP"
fi

# A script that fails to parse does not stop the engine, and the tests that
# needed it can still report PASS, so the log is checked as well.
LOG=$(mktemp)
"$ROOT/tools/godot.sh" --headless --fixed-fps 60 res://tests/test_runner.tscn -- "$@" 2>&1 | tee "$LOG"
STATUS=$(grep -c "^TEST_SUMMARY" "$LOG")
FAILED=$(grep -c "^FAIL " "$LOG")
BROKEN=$(grep -cE "SCRIPT ERROR|SHADER ERROR|Parse Error|Compile Error" "$LOG")
rm -f "$LOG"

if [ "$BROKEN" -gt 0 ]; then
	echo "test.sh: $BROKEN script or shader error line(s) in the log" >&2
	exit 3
fi
if [ "$STATUS" -eq 0 ]; then
	echo "test.sh: the run ended without a TEST_SUMMARY line" >&2
	exit 2
fi
[ "$FAILED" -eq 0 ]
