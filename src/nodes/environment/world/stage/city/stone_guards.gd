class_name StoneGuards
extends UnseenStone
## A file of guards. Only he interests them, whoever comes within reach of the first spear dies. The first one's feet are its place.
## Until the take begins they sleep, grey and with their spears upright, and they hold while he is on the take's place.

## the first one begins to lower his spear
signal lowered
## all their spears knock on the ground
signal stepped

## px of a turn from edge to edge, and rad they lean
const STRIDE := 15.0
const LEAN := 0.075
## px between two knocks
const STEP := STRIDE * 4.0
const AWAKE := &"awake"
## s it takes to lower a spear, and by how much the next one is later
const LOWERS := 0.22
const NEXT := 0.025
const BREAST := Rect2(-10.0, -46.0, 20.0, 46.0)

@export_range(1, 60) var count := 3
@export var apart := 22.0
## 1 they come from the left, -1 from the right
@export_range(-1, 1, 2) var facing := 1
@export var speed := 270.4
## px from their post to where they halt
@export var goes := 2000.0
## px of the spears, to either side and up
@export var spear := Vector2(38.0, 80.0)
## with every round they are back at their post
@export var returns := false
## s after the take began
@export var wakes_after := 0.0
@export var front: Node2D
@export var guard: Sprite2D

var _walked := 0.0
# s since they began to lower their spears
var _awake_for := 0.0

@onready var _file: Array[Sprite2D] = [guard]


func _ready() -> void:
	front.scale.x = facing
	for i in range(1, count):
		var next: Sprite2D = guard.duplicate()
		next.position.x = -apart * i
		next.frame_coords.x = mini(i, guard.hframes - 1)
		body.add_child(next)
		_file.append(next)
	stones.assign(_file)
	super()
	_hold_spears()


func _physics_process(delta: float) -> void:
	super(delta)
	if is_asleep():
		return
	_wake(delta)
	if _awake_for >= LOWERS and _spears().has_point(_player.global_position):
		_player.die()


func is_asleep() -> bool:
	return super() or stage.is_played or stage.take.is_home()


func seen_at() -> Rect2:
	return Rect2(front.global_position + BREAST.position, BREAST.size)


func stir(delta: float) -> float:
	var to := clampf((_player.global_position.x - global_position.x) * facing, 0.0, goes)
	var before := _walked
	_walked = move_toward(_walked, to, speed * delta)
	_stand_there()
	if floori(_walked / STEP) != floori(before / STEP):
		stepped.emit()
	return absf(_walked - before) / delta


func go_back() -> void:
	if returns:
		reset()


func reset() -> void:
	_walked = 0.0
	super()
	if not stage.take.has_begun():
		_awake_for = -wakes_after
		_hold_spears()
	_stand_there()


func _wake(delta: float) -> void:
	if _awake_for >= LOWERS + NEXT * count:
		return
	var was := _awake_for
	_awake_for += delta
	if was <= 0.0 and _awake_for > 0.0:
		lowered.emit()
	_hold_spears()


# the pictures go from lowered to upright
func _hold_spears() -> void:
	for i in _file.size():
		var part := clampf((_awake_for - NEXT * i) / LOWERS, 0.0, 1.0)
		_file[i].frame_coords.y = ceili((1.0 - part) * (guard.vframes - 1))
		_file[i].set_instance_shader_parameter(AWAKE, part)


func _stand_there() -> void:
	front.position.x = _walked * facing
	for i in _file.size():
		var tilt := LEAN * sin(_walked / STRIDE * PI + i * 1.9)
		_file[i].rotation = tilt
		_file[i].position.y = -9.0 * sin(absf(tilt))


func _spears() -> Rect2:
	var there := front.global_position
	var length := spear.x + apart * (count - 1)
	return Rect2(there.x - (length if facing > 0 else spear.x), there.y - spear.y, length + spear.x, spear.y)
