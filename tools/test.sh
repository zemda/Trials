#!/bin/sh
# usage: tools/test.sh [--changed[=ref]] [--list] [--jobs=N] [--cases=a,b] [--filter=substr]
# exit: 0 pass, 1 check failed, 2 no summary, 3 script or shader error

ROOT=$(cd "$(dirname "$0")/.." && pwd)

CHANGED=0
CHANGED_REF=""
LIST_ONLY=0
JOBS=1

n=$#
while [ "$n" -gt 0 ]; do
	arg=$1
	shift
	n=$((n - 1))
	case "$arg" in
		--changed)
			CHANGED=1
			;;
		--changed=*)
			CHANGED=1
			CHANGED_REF=${arg#--changed=}
			;;
		--list)
			LIST_ONLY=1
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

WORK=$(mktemp -d "${TMPDIR:-/tmp}/trials-test.XXXXXX")
PIDS=""

cleanup() {
	for pid in $PIDS; do
		kill "$pid" 2>/dev/null || true
	done
	rm -rf "$WORK"
}
trap cleanup EXIT INT TERM

if [ "$CHANGED" -eq 1 ]; then
	if ! command -v python3 >/dev/null 2>&1; then
		echo "test.sh: python3 is required for --changed" >&2
		exit 2
	fi
	if [ -n "$CHANGED_REF" ]; then
		python3 "$ROOT/tools/affected_tests.py" --ref "$CHANGED_REF" >"$WORK/affected.txt"
	else
		python3 "$ROOT/tools/affected_tests.py" >"$WORK/affected.txt"
	fi
	RC=$?
	if [ "$RC" -ne 0 ]; then
		exit "$RC"
	fi

	if [ ! -s "$WORK/affected.txt" ]; then
		echo "test.sh: no test cases affected"
		exit 0
	fi

	cat "$WORK/affected.txt"
	if [ "$LIST_ONLY" -eq 1 ]; then
		exit 0
	fi

	cut -d: -f1 "$WORK/affected.txt" >"$WORK/cases.txt"
	CASE_COUNT=$(wc -l <"$WORK/cases.txt" | tr -d ' ')
	if [ "$JOBS" -gt "$CASE_COUNT" ]; then
		JOBS=$CASE_COUNT
	fi
	set -- "$@" "--cases-file=$WORK/cases.txt"
elif [ "$LIST_ONLY" -eq 1 ]; then
	(cd "$ROOT/src/tests/cases" && for f in test_*.gd; do [ -f "$f" ] && printf '%s\n' "${f%.gd}"; done) | LC_ALL=C sort
	exit 0
fi

# headless runs don't refresh the class cache, so re-import when scripts changed
STAMP="$ROOT/src/.godot/.test_scripts"
SCRIPTS=$(cd "$ROOT/src" && find . -name "*.gd" ! -path "./.godot/*" | LC_ALL=C sort | cksum)
if [ "$(cat "$STAMP" 2>/dev/null)" != "$SCRIPTS" ]; then
	# first import of a fresh checkout misses some UIDs, the second is clean
	"$ROOT/tools/godot.sh" --headless --import >/dev/null 2>&1
	"$ROOT/tools/godot.sh" --headless --import >/dev/null 2>&1
	mkdir -p "$ROOT/src/.godot"
	printf '%s\n' "$SCRIPTS" >"$STAMP"
fi

if [ "$JOBS" -eq 1 ]; then
	LOG="$WORK/shard_1.log"
	"$ROOT/tools/godot.sh" --headless --fixed-fps 60 res://tests/test_runner.tscn -- "$@" 2>&1 | tee "$LOG"
	STATUS=$(grep -c "^TEST_SUMMARY " "$LOG" || true)
	FAILED=$(grep -c "^FAIL " "$LOG" || true)
	BROKEN=$(grep -cE "SCRIPT ERROR|SHADER ERROR|Parse Error|Compile Error" "$LOG" || true)

	if [ "$BROKEN" -gt 0 ]; then
		echo "test.sh: $BROKEN script or shader error line(s) in the log" >&2
		exit 3
	fi
	if [ "$STATUS" -eq 0 ]; then
		echo "test.sh: the run ended without a TEST_SUMMARY line" >&2
		exit 2
	fi
	[ "$FAILED" -eq 0 ]
	exit $?
fi

i=1
while [ "$i" -le "$JOBS" ]; do
	TRIALS_TEST_HOME="$WORK/home_$i" \
		"$ROOT/tools/godot.sh" --headless --fixed-fps 60 res://tests/test_runner.tscn -- "$@" "--shard=$i/$JOBS" \
		>"$WORK/shard_$i.log" 2>&1 &
	PIDS="$PIDS $!"
	i=$((i + 1))
done

for pid in $PIDS; do
	wait "$pid" || true
done
PIDS=""

TOTAL_BROKEN=0
MISSING_SUMMARY=0
TOTAL_FAILED=0

i=1
while [ "$i" -le "$JOBS" ]; do
	LOG="$WORK/shard_$i.log"
	grep -v "^TEST_SUMMARY " "$LOG" || true
	STATUS=$(grep -c "^TEST_SUMMARY " "$LOG" || true)
	FAILED=$(grep -c "^FAIL " "$LOG" || true)
	BROKEN=$(grep -cE "SCRIPT ERROR|SHADER ERROR|Parse Error|Compile Error" "$LOG" || true)
	TOTAL_BROKEN=$((TOTAL_BROKEN + BROKEN))
	TOTAL_FAILED=$((TOTAL_FAILED + FAILED))
	if [ "$STATUS" -eq 0 ]; then
		MISSING_SUMMARY=$((MISSING_SUMMARY + 1))
	fi
	i=$((i + 1))
done

if [ "$MISSING_SUMMARY" -eq 0 ] && command -v python3 >/dev/null 2>&1; then
	python3 - "$WORK" "$JOBS" <<'PY'
import json, sys
from pathlib import Path

work = Path(sys.argv[1])
jobs = int(sys.argv[2])
merged = {
	"tests": 0,
	"failed": 0,
	"failures": [],
	"metrics": {},
	"durations_ms": {},
	"case_durations_ms": {},
}
for i in range(1, jobs + 1):
	for line in (work / f"shard_{i}.log").read_text(encoding="utf-8", errors="replace").splitlines():
		if line.startswith("TEST_SUMMARY "):
			data = json.loads(line[len("TEST_SUMMARY "):])
			merged["tests"] += int(data.get("tests", 0))
			merged["failed"] += int(data.get("failed", 0))
			merged["failures"].extend(data.get("failures", []))
			merged["metrics"].update(data.get("metrics", {}))
			merged["durations_ms"].update(data.get("durations_ms", {}))
			merged["case_durations_ms"].update(data.get("case_durations_ms", {}))
print("TEST_SUMMARY " + json.dumps(merged, sort_keys=True, separators=(",", ":")))
PY
fi

if [ "$TOTAL_BROKEN" -gt 0 ]; then
	echo "test.sh: $TOTAL_BROKEN script or shader error line(s) in the log" >&2
	exit 3
fi
if [ "$MISSING_SUMMARY" -gt 0 ]; then
	echo "test.sh: $MISSING_SUMMARY shard(s) ended without a TEST_SUMMARY line" >&2
	exit 2
fi
[ "$TOTAL_FAILED" -eq 0 ]
