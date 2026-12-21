#!/bin/sh
# shots of a level plus one contact sheet of them, the sheet's path is printed
# usage: tools/shot.sh [--size=WxH] [--out=dir] <level> <x,y[,sky seconds][@player x,player y]>...
#        tools/shot.sh [--size=WxH] [--out=dir] [--count=N] <level> guide|<guide.res>
# <level> is a number or a res:// scene, "guide" spreads N shots (6) along the level's own guide

ROOT=$(cd "$(dirname "$0")/.." && pwd)
SIZE=""
OUT=""
COUNT=6

usage() {
	sed -n '2,5s/^# //p' "$0" >&2
	exit 2
}

while [ $# -gt 0 ]; do
	case "$1" in
		--size=*) SIZE=${1#--size=} ;;
		--out=*) OUT=${1#--out=} ;;
		--count=*) COUNT=${1#--count=} ;;
		--*) usage ;;
		*) break ;;
	esac
	shift
done
[ $# -ge 2 ] || usage

case "$1" in
	*.tscn)
		SCENE=$1
		NAME=$(basename "$1" .tscn)
		;;
	*)
		NUMBER=${1#level}
		NUMBER=$(printf %02d "${NUMBER#0}") || usage
		SCENE="res://levels/level$NUMBER/Level$NUMBER.tscn"
		NAME=level$NUMBER
		;;
esac
shift
if [ ! -f "$ROOT/src/${SCENE#res://}" ]; then
	echo "shot.sh: no scene $SCENE" >&2
	exit 2
fi

SHOTS=0
n=$#
while [ "$n" -gt 0 ]; do
	spec=$1
	shift
	n=$((n - 1))
	case "$spec" in
		guide)
			SHOTS=$((SHOTS + COUNT))
			spec="guide:$COUNT"
			;;
		*.res)
			case "$spec" in
				res://*|/*) ;;
				*) spec="$PWD/$spec" ;;
			esac
			SHOTS=$((SHOTS + COUNT))
			spec="guide:$COUNT:$spec"
			;;
		*,*)
			SHOTS=$((SHOTS + 1))
			;;
		*)
			usage
			;;
	esac
	set -- "$@" "$spec"
done

OUT=${OUT:-$ROOT/.test_home/shots/$NAME}
mkdir -p "$OUT" || exit 2
OUT=$(cd "$OUT" && pwd)
LOG="$OUT/shot.log"

"$ROOT/tools/import.sh"
# its own profile, the capture settings must not reach the tests
export TRIALS_TEST_HOME="${TRIALS_TEST_HOME:-$ROOT/.test_home/shot}"
# the stamp above only follows scripts, art may have changed too
"$ROOT/tools/godot.sh" --headless --import >"$OUT/import.log" 2>&1

PID=""
DOG=""
stop() {
	[ -z "$PID$DOG" ] || kill $PID $DOG 2>/dev/null
}
trap 'stop; exit 130' INT TERM

LIMIT=$((90 + 5 * SHOTS))
for DRIVER in vulkan opengl3; do
	rm -f "$OUT"/shot_*.png "$OUT/sheet.png"
	"$ROOT/tools/godot.sh" --rendering-driver $DRIVER ${SIZE:+--resolution "$SIZE"} \
		res://tests/tools/screenshot.tscn -- "$SCENE" "$OUT" sheet "$@" >"$LOG" 2>&1 &
	PID=$!
	( trap 'kill $nap 2>/dev/null; exit' TERM; sleep "$LIMIT" & nap=$!; wait $nap; kill $PID 2>/dev/null ) &
	DOG=$!
	wait $PID
	kill $DOG 2>/dev/null
	wait $DOG 2>/dev/null
	PID=""
	DOG=""
	if [ -f "$OUT/sheet.png" ]; then
		echo "$OUT/sheet.png"
		exit 0
	fi
done

grep -E "ERROR" "$LOG" | head -10 >&2
echo "shot.sh: no sheet, see $LOG" >&2
exit 1
