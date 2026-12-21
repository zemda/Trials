#!/bin/sh
# Godot against src/ with offline backend, throwaway HOME (TRIALS_TEST_HOME to override) and silent audio
# tools/godot.sh --headless --import
# tools/godot.sh --headless --fixed-fps 60 res://tests/test_runner.tscn -- --filter=pathfinding
# On macOS nothing shows on screen, TRIALS_WINDOW=1 opens a normal window.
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

ARGS=$#
set -- --audio-driver Dummy --path "$ROOT/src" "$@"
case " $* " in
	*" --headless "*) exec "$GODOT" "$@" ;;
esac
if [ "${TRIALS_WINDOW:-}" = 1 ] || [ "$(uname)" != Darwin ]; then
	exec "$GODOT" "$@"
fi
[ "$ARGS" -gt 0 ] || echo "godot.sh: the game runs without a window, TRIALS_WINDOW=1 shows it" >&2

# the size the settings panel gives the window on the built-in screen
SIZE=2352x1330
PREVIOUS=""
for ARG; do
	[ "$PREVIOUS" != --resolution ] || SIZE=$ARG
	PREVIOUS=$ARG
done

# run from outside its .app the engine gets no dock icon
# metal keeps its shader cache per path, a new one costs 20 s of compiling
ENGINE=$(realpath "$(command -v "$GODOT")")
LINK="$(getconf DARWIN_USER_CACHE_DIR)trials/Godot"
if [ "$(readlink "$LINK")" != "$ENGINE" ]; then
	mkdir -p "${LINK%/*}"
	ln -s "$ENGINE" "$LINK.$$" && mv -f "$LINK.$$" "$LINK"
fi

# --embedded is how the editor's game view runs a game, it has no window but waits for the editor to send a size
SOCKET=$(mktemp -u "${TMPDIR:-/tmp}/trials.XXXXXX")
exec perl -MIO::Socket::UNIX -e '
	my ($path, $width, $height) = splice @ARGV, 0, 3;
	my $editor = IO::Socket::UNIX->new(Local => $path, Listen => 1, Timeout => 1) or die "$path: $!\n";
	if (!(fork // die "fork: $!\n")) {
		close STDOUT;
		close STDERR;
		my $game;
		$game = $editor->accept until $game or getppid == 1;
		unlink $path;
		exit unless $game;
		# ["embed:window_size", main thread, [Vector2i(width, height)]] as godot packs variants
		syswrite $game, pack "V/a*", pack "V3 V/a* x3 V7", 28, 3, 4, "embed:window_size", 2, 1, 28, 1, 6, $width, $height;
		shutdown $game, 1;
		1 while sysread $game, my $output, 65536;
		exit;
	}
	exec @ARGV;
' "$SOCKET" "${SIZE%x*}" "${SIZE#*x}" "$LINK" --embedded --remote-debug "unix://$SOCKET" --ignore-error-breaks \
	--wid 1 --editor-pid 1 --resolution "$SIZE" "$@"
