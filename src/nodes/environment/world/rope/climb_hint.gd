class_name ClimbHint
extends Node2D
## The keys for climbing, where he needs them first. Gone for good once he has climbed.

const DIM := 0.35
const FLARE := 5.0

## px round it in which it looks after him
@export var near := 260.0
## px up by hand until he knows how
@export var learns := 32.0

@export_storage var _known := false

var _hangs := false
var _climbed := 0.0

@onready var _key: Label = $Slot/Row/Key
@onready var _player := GameManager.get_player()


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	reset()


func reset() -> void:
	visible = not _known
	set_physics_process(visible)
	modulate.a = DIM
	_climbed = 0.0
	_show_key(false)


func _physics_process(delta: float) -> void:
	if _player.global_position.distance_to(global_position) > near:
		return
	if _hangs != _player.is_attached_to_rope:
		_show_key(not _hangs)
	if _hangs:
		_climbed += maxf(-_player.velocity.y, 0.0) * delta
	if not _known and _climbed > learns:
		_known = true
		LevelManager.of(self).keep_now(self)
	var goal := 0.0 if _known else 1.0 if _hangs or Climbable.find_in_reach(_player) != null else DIM
	modulate.a = move_toward(modulate.a, goal, FLARE * delta)
	if modulate.a == 0.0:
		hide()
		set_physics_process(false)


func _show_key(hangs: bool) -> void:
	_hangs = hangs
	_key.text = AbilityInputs.label(&"climb_rope_up" if hangs else &"attach_rope")
