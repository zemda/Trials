class_name GuideLeg
extends Resource

@export var name := ""
## where a respawn puts the player for this leg, a checkpoint flag or the level start
@export var origin := Vector2.ZERO
@export var ends_in_exit := false
@export var recording := PackedByteArray()
## hook or held rope at each sample, empty when there is none
@export var lines: Array[PackedVector2Array] = []
@export var shot_times := PackedFloat32Array()
@export var shot_targets := PackedVector2Array()
@export var shot_ends := PackedFloat32Array()

var _part: RecordingPart


func part() -> RecordingPart:
	if _part == null:
		_part = RecordingPart.unpack(recording, true)
	return _part


func player() -> RecordedPlayer:
	return part().player if part() != null else RecordedPlayer.new()


func duration() -> float:
	return part().end()


func start() -> Vector2:
	return player().place_at(0)


func end() -> Vector2:
	return player().place_at(player().size() - 1)


func sample_at(time: float) -> int:
	return int(part().sample_at(time))


## the end of the wait he is in at `time`
func moves_again_at(time: float) -> float:
	var track := player()
	var i := sample_at(time)
	while i + 1 < track.size() and track.place_at(i + 1) == track.place_at(i) and lines[i + 1] == lines[i]:
		i += 1
	return part().start + i * part().interval


func line_at(time: float) -> PackedVector2Array:
	return lines[sample_at(time)]


## the shot whose aim is shown at `time`, from `lead` seconds before it is fired until the hook lets go
func shot_at(time: float, lead: float) -> int:
	for i in shot_times.size():
		if time >= shot_times[i] - lead and time <= shot_ends[i]:
			return i
	return -1
