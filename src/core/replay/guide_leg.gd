class_name GuideLeg
extends Resource

@export var name := ""
## where a respawn puts the player for this leg, a checkpoint flag or the level start
@export var origin := Vector2.ZERO
@export var ends_in_exit := false
@export var ghost := PackedByteArray()
## hook or held rope at each ghost sample, empty when there is none
@export var lines: Array[PackedVector2Array] = []
@export var shot_times := PackedFloat32Array()
@export var shot_targets := PackedVector2Array()
@export var shot_ends := PackedFloat32Array()
@export var world := PackedByteArray()

var _run: GhostRun
var _world: WorldTrack


func run() -> GhostRun:
	if _run == null:
		_run = GhostRun.from_bytes(ghost)
		_run.world = world_track()
	return _run


func world_track() -> WorldTrack:
	if _world == null and not world.is_empty():
		_world = WorldTrack.from_bytes(world)
	return _world


func duration() -> float:
	return run().times[-1] if run() and run().sample_count() > 0 else 0.0


func start() -> Vector2:
	return run().positions[0]


func end() -> Vector2:
	return run().positions[-1]


func sample_at(time: float) -> int:
	return clampi(run().times.bsearch(time, false) - 1, 0, run().sample_count() - 1)


func line_at(time: float) -> PackedVector2Array:
	return lines[sample_at(time)]


func is_still_at(time: float) -> bool:
	var i := sample_at(time)
	return i + 1 < run().sample_count() and run().positions[i] == run().positions[i + 1] and lines[i].is_empty()


## the shot whose aim is shown at `time`, from `lead` seconds before it is fired until the hook lets go
func shot_at(time: float, lead: float) -> int:
	for i in shot_times.size():
		if time >= shot_times[i] - lead and time <= shot_ends[i]:
			return i
	return -1
