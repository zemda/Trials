class_name SoundKit
extends Resource
## what a map sounds like: its own folder comes first, then the material, then what all maps share

const SHARED := "res://assets/effects_sounds/shared"

## sounds of this map alone, one with a shared name takes its place
@export_dir var folder: String:
	set(value):
		folder = value
		_own = _shelf(value)
## material of the blocks
@export_dir var ground: String:
	set(value):
		ground = value
		_ground = _shelf(value)
## material of everything else he can touch
@export_dir var things: String:
	set(value):
		things = value
		_things = _shelf(value)
## the steady sound under the open sky and the one between walls
@export var bed := &"bed"
@export var room := &"room"
## dB the bed rises and falls with the breeze that leans the grass
@export_range(0.0, 12.0, 0.5) var breath := 0.0
## how far the two beds drift apart in pitch and loudness, so that no round of them is heard twice
@export_range(0.0, 0.2, 0.01) var drifts := 0.0
## how much of a blow the place gives back
@export_range(0.0, 1.0, 0.05) var answer := 1.0
## small sounds of the place itself and the seconds between two of a kind
@export var now_and_then: Dictionary[StringName, float] = {}
## dB a sound is turned up or down on this map, by its key
@export var trims: Dictionary[StringName, float] = {}

var _own: Dictionary[StringName, Array] = {}
var _ground: Dictionary[StringName, Array] = {}
var _things: Dictionary[StringName, Array] = {}
var _shared := _shelf(SHARED)


func takes(key: StringName, on_ground := false) -> Array:
	if _own.has(key):
		return _own[key]
	return (_ground if on_ground else _things).get(key, _shared.get(key, []))


func gain(key: StringName) -> float:
	return db_to_linear(trims.get(key, 0.0))


# step_1 and step_2 are takes of step
static func _shelf(path: String) -> Dictionary[StringName, Array]:
	var found: Dictionary[StringName, Array] = {}
	for file in ResourceLoader.list_directory(path):
		if file.get_extension() in ["wav", "ogg"]:
			var key := StringName(file.get_basename().rstrip("0123456789").trim_suffix("_"))
			found.get_or_add(key, []).append(load(path.path_join(file)))
	return found
