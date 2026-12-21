#!/bin/sh
# usage: tools/test.sh [--list] [--jobs=N] [--cases=a,b] [--filter=substr] [--metrics] [--verbose]
# prints failures and one result line, the whole run is kept in src/.godot/test_logs/last.log
# exit: 0 pass, 1 check failed, 2 no summary, 3 script or shader error

ROOT=$(cd "$(dirname "$0")/.." && pwd)

LIST_ONLY=0
JOBS=1
METRICS=0
VERBOSE=0

n=$#
while [ "$n" -gt 0 ]; do
	arg=$1
	shift
	n=$((n - 1))
	case "$arg" in
		--list)
			LIST_ONLY=1
			;;
		--metrics)
			METRICS=1
			;;
		--verbose)
			VERBOSE=1
			;;
		--jobs=*)
			JOBS=${arg#--jobs=}
			;;
		-j)
			if [ "$n" -eq 0 ]; then
				echo "test.sh: -j requires a positive integer" >&2
				exit 2
			fi
			JOBS=$1
			shift
			n=$((n - 1))
			;;
		-j*)
			JOBS=${arg#-j}
			;;
		*)
			set -- "$@" "$arg"
			;;
	esac
done

case "$JOBS" in
	''|*[!0-9]*|0)
		echo "test.sh: --jobs must be a positive integer (got: $JOBS)" >&2
		exit 2
		;;
esac

# a double slash in HOME breaks listing user:// folders
TMP=${TMPDIR:-/tmp}
WORK=$(mktemp -d "${TMP%/}/trials-test.XXXXXX")
PIDS=""

cleanup() {
	for pid in $PIDS; do
		kill "$pid" 2>/dev/null || true
	done
	rm -rf "$WORK"
}
trap cleanup EXIT INT TERM

if [ "$LIST_ONLY" -eq 1 ]; then
	(cd "$ROOT/src/tests/cases" && for f in test_*.gd; do [ -f "$f" ] && printf '%s\n' "${f%.gd}"; done) | LC_ALL=C sort
	exit 0
fi

"$ROOT/tools/import.sh"

KEPT="$ROOT/src/.godot/test_logs/last.log"
mkdir -p "$(dirname "$KEPT")"
STARTED=$(date +%s)

if [ "$JOBS" -eq 1 ]; then
	"$ROOT/tools/godot.sh" --headless --fixed-fps 60 res://tests/test_runner.tscn -- "$@" \
		>"$WORK/shard_1.log" 2>&1 &
	PIDS="$!"
else
	i=1
	while [ "$i" -le "$JOBS" ]; do
		TRIALS_TEST_HOME="$WORK/home_$i" \
			"$ROOT/tools/godot.sh" --headless --fixed-fps 60 res://tests/test_runner.tscn -- "$@" "--shard=$i/$JOBS" \
			>"$WORK/shard_$i.log" 2>&1 &
		PIDS="$PIDS $!"
		i=$((i + 1))
	done
fi

TAIL=""
if [ "$VERBOSE" -eq 1 ] && [ "$JOBS" -eq 1 ]; then
	tail -f "$WORK/shard_1.log" &
	TAIL=$!
fi
for pid in $PIDS; do
	wait "$pid" || true
done
PIDS=""
if [ -n "$TAIL" ]; then
	sleep 0.2
	kill "$TAIL" 2>/dev/null
fi

: >"$KEPT"
MISSING_SUMMARY=0
TESTS=0
i=1
while [ "$i" -le "$JOBS" ]; do
	LOG="$WORK/shard_$i.log"
	cat "$LOG" >>"$KEPT"
	COUNT=$(sed -n 's/^TEST_SUMMARY .*"tests":\([0-9]*\)}$/\1/p' "$LOG" | tail -1)
	if [ -z "$COUNT" ]; then
		MISSING_SUMMARY=$((MISSING_SUMMARY + 1))
	else
		TESTS=$((TESTS + COUNT))
	fi
	i=$((i + 1))
done

FAILED=$(grep -c "^FAIL " "$KEPT" || true)
BROKEN=$(grep -cE "SCRIPT ERROR|SHADER ERROR|Parse Error|Compile Error" "$KEPT" || true)

if [ "$VERBOSE" -eq 1 ] && [ "$JOBS" -gt 1 ]; then
	cat "$KEPT"
fi
if [ "$VERBOSE" -eq 0 ]; then
	grep -E "^FAIL |SCRIPT ERROR|SHADER ERROR|Parse Error|Compile Error" "$KEPT" | head -40
fi
if [ "$METRICS" -eq 1 ]; then
	grep "^METRIC " "$KEPT"
fi
echo "test.sh: $TESTS tests, $FAILED failed, $(($(date +%s) - STARTED)) s, log in ${KEPT#"$ROOT/"}"

if [ "$BROKEN" -gt 0 ]; then
	echo "test.sh: $BROKEN script or shader error line(s) in the log" >&2
	exit 3
fi
if [ "$MISSING_SUMMARY" -gt 0 ]; then
	echo "test.sh: $MISSING_SUMMARY run(s) ended without a TEST_SUMMARY line" >&2
	exit 2
fi
[ "$FAILED" -eq 0 ]
