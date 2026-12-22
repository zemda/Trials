extends FSMState

## ticks it hangs on at the end, the hand is as late as it was with him
const HANGS_ON := 20

var _sample := 0
var _has_string := false


func _enter() -> void:
	_sample = 0
	_has_string = false


func update(_delta: float) -> void:
	var track: RecordedPlayer = host.part.player
	var shown := mini(_sample, host.part.samples - 1)
	host.place = track.place_at(shown)
	host.figure.act(track, shown, host.place, _sample == 0)
	var pulls := track.figure_at(shown) & RigStateCodec.BIT_ROPE != 0
	if pulls and not _has_string:
		host.pulls_string()
	_has_string = pulls
	_sample += 1


func _transition() -> int:
	return states.LEAVES if _sample > host.part.samples + HANGS_ON else states.NONE
