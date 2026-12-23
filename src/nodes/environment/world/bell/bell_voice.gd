class_name BellVoice
extends SoundCue

const GROUP := &"bell_voices"
# F sharp, C sharp, B: from one bell to the next it is a tune
const TUNE: Array[float] = [1.0, 0.75, 4.0 / 3.0]
const FAR := 1400.0

## its own sound, else by its size and emblem
@export var key: StringName

@onready var _bell: Bell = get_parent()


func _ready() -> void:
	add_to_group(GROUP)


func ring() -> void:
	if note == 0.0:
		_find_voice()
	say(key)


func _find_voice() -> void:
	note = 1.0
	if key != &"":
		return
	if _bell.emblem != null:
		key = StringName("bell_" + _bell.emblem.resource_path.get_file().get_basename())
		return
	key = &"deep" if _bell.deep else &"bell"
	reach = maxf(reach, FAR) if _bell.deep else reach
	note = TUNE[_place_in_row() % TUNE.size()]


func _place_in_row() -> int:
	var before := 0
	for other: BellVoice in get_tree().get_nodes_in_group(GROUP):
		before += int(other.global_position.x < global_position.x)
	return before
