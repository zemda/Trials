class_name Costume
extends Node2D
## Hangs on a hook, drops on him when he walks under it, goes up again when he comes back or walks under another.
## In a take it is part of what the puppet plays.

## over his head or off again
signal changed

const GROUP := &"costumes"
const DROPS_IN := 0.16
const RISES_IN := 0.5
## z of what he wears on his back
const BEHIND_HIM := 0

## an ability he has while he wears it
@export var lends: StringName
## px below the hook and to the side he has to be, on the floor
@export var within := Vector2(10.0, 80.0)
## what of him who plays in it kills at a touch, from his place, he looks right. Empty: nothing
@export var strikes := Rect2()
## it goes back to the hook with every take, without one it stays on him
@export var stage: TakeStage

var is_worn := false

var _player: Player
# he has to go away from under it once
var _may_change := true
## 0 on the hook, 1 on him
var _way := 0.0
var _way_before := 0.0

@onready var look: CostumeLook = $Look
@onready var _look_z := look.z_index


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(LevelManager.RESETS)
	# after he has moved, before the take is kept
	process_physics_priority = 9
	process_priority = 9
	_player = GameManager.get_player()
	if stage != null:
		stage.began.connect(reset)
		stage.broke_off.connect(_put_off)


func reset() -> void:
	_put_off()
	_way = 0.0
	_way_before = 0.0
	_may_change = false


## he has it, and what it lends
func is_on_him() -> bool:
	return is_worn and _way >= 1.0


## a puppet has it, the hook is empty
func is_away() -> bool:
	return stage != null and stage.cast.wears(self)


func _physics_process(delta: float) -> void:
	var was_on := is_on_him()
	_way_before = _way
	_way = move_toward(_way, float(is_worn), delta / (DROPS_IN if is_worn else RISES_IN))
	if is_on_him() and not was_on:
		_lend(true)
	var is_under := _is_under()
	if is_under and _may_change and not is_away():
		if is_worn:
			_put_off()
		else:
			_put_on()
	_may_change = not is_under


func _is_under() -> bool:
	var away := _player.global_position - global_position
	return _player.is_on_floor() and absf(away.x) <= within.x and away.y > 0.0 and away.y <= within.y


func _put_on() -> void:
	for other: Costume in get_tree().get_nodes_in_group(GROUP):
		other._put_off()
	is_worn = true
	changed.emit()


func _put_off() -> void:
	if is_on_him():
		_lend(false)
	if is_worn:
		is_worn = false
		changed.emit()


func _lend(on: bool) -> void:
	if not lends.is_empty():
		_player.abilities.lend(AbilityCatalog.flag(lends), on)


func _process(delta: float) -> void:
	look.visible = not is_away()
	if _way_before == 0.0 and _way == 0.0:
		look.z_index = _look_z
		look.global_position = global_position
		look.move(null, delta)
		return
	var rig: PlayerRig = _player.get_node(^"Rig")
	var way := lerpf(_way_before, _way, Engine.get_physics_interpolation_fraction())
	look.z_index = BEHIND_HIM if look.is_behind() else _look_z
	look.global_position = global_position.lerp(look.seat(rig.view.shown_pose()), way * way)
	look.flip_h = is_worn and _player.animated_sprite_2d.flip_h
	look.move(rig.input if is_worn else null, delta)
