#!/bin/sh
# usage: tools/test.sh [--list] [--jobs=N] [--cases=a,b] [--filter=substr] [--metrics] [--verbose] [--no-retry]
# prints failures and one result line, the whole run is kept in src/.godot/test_logs/last.log
# exit: 0 pass, 1 check failed, 2 no summary, 3 script or shader error

ROOT=$(cd "$(dirname "$0")/.." && pwd)

LIST_ONLY=0
JOBS=1
METRICS=0
VERBOSE=0
RETRY=1
ERRORS="SCRIPT ERROR|SHADER ERROR|Parse Error|Compile Error"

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
		--no-retry)
			RETRY=0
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
BROKEN=$(grep -cE "$ERRORS" "$KEPT" || true)

again() {
	log="$WORK/again_$1.log"
	shift
	TRIALS_TEST_HOME="$log.home" \
		"$ROOT/tools/godot.sh" --headless --fixed-fps 60 res://tests/test_runner.tscn -- "$@" >"$log" 2>&1 &
	PIDS=$!
	wait $! || true
	PIDS=""
}

# with several jobs a dead shard and up to 5 failed cases are repeated, one engine at a time
JUDGED=$KEPT
REPEATED=""
NAMES=$(sed -n 's/^FAIL \(test_[A-Za-z0-9_]*\)\..*/\1/p' "$KEPT" | sort -u)
if [ "$RETRY" -eq 1 ] && [ "$JOBS" -gt 1 ] && [ "$BROKEN" -eq 0 ] && [ $((FAILED + MISSING_SUMMARY)) -gt 0 ] &&
	[ "$(echo $NAMES | wc -w)" -le 5 ] && ! grep "^FAIL " "$KEPT" | grep -qvE "^FAIL test_[A-Za-z0-9_]+\."; then
	REPEATED=$NAMES
	i=1
	while [ "$i" -le "$JOBS" ]; do
		if ! grep -q "^TEST_SUMMARY " "$WORK/shard_$i.log"; then
			again "shard_$i" "$@" "--shard=$i/$JOBS"
			COUNT=$(sed -n 's/^TEST_SUMMARY .*"tests":\([0-9]*\)}$/\1/p' "$log")
			TESTS=$((TESTS + ${COUNT:-0}))
			REPEATED="$REPEATED $(sed -n 's/^RUN  \([^.]*\)\..*/\1/p' "$WORK/shard_$i.log" | tail -1)"
		fi
		i=$((i + 1))
	done
	if [ -n "$NAMES" ]; then
		for arg; do
			shift; case "$arg" in --cases=*) ;; *) set -- "$@" "$arg" ;; esac
		done
		again cases "$@" "--cases=$(echo $NAMES | tr ' ' ,)"
	fi
	JUDGED="$WORK/judged.log"
	cat "$WORK"/again_*.log | tee "$JUDGED" >>"$KEPT"
	MISSING_SUMMARY=$(grep -L "^TEST_SUMMARY " "$WORK"/again_*.log | grep -c . || true)
	FAILED=$(grep -c "^FAIL " "$JUDGED" || true)
	BROKEN=$(grep -cE "$ERRORS" "$JUDGED" || true)
fi

if [ "$VERBOSE" -eq 1 ] && [ "$JOBS" -gt 1 ]; then
	cat "$KEPT"
fi
if [ "$VERBOSE" -eq 0 ]; then
	grep -E "^FAIL |$ERRORS" "$JUDGED" | head -40
fi
if [ "$METRICS" -eq 1 ]; then
	grep "^METRIC " "$KEPT"
fi
echo "test.sh: $TESTS tests, $FAILED failed, $(($(date +%s) - STARTED)) s, log in ${KEPT#"$ROOT/"}"
for name in $(printf '%s\n' $REPEATED | sort -u); do
	if grep -q "^CASE $name " "$JUDGED" && ! grep -q "^FAIL $name\\." "$JUDGED"; then
		echo "test.sh: $name passed alone, failed in the parallel run"
	fi
done

if [ "$BROKEN" -gt 0 ]; then
	echo "test.sh: $BROKEN script or shader error line(s) in the log" >&2
	exit 3
fi
if [ "$MISSING_SUMMARY" -gt 0 ]; then
	echo "test.sh: $MISSING_SUMMARY run(s) ended without a TEST_SUMMARY line" >&2
	exit 2
fi
[ "$FAILED" -eq 0 ]
