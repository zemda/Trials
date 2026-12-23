class_name LeapingHound
extends UnseenStone
## A stone dog behind his place. In the first take it hunts him, from then on whoever led it that time. A look holds it anywhere,
## in the air as well, and its back carries. Its place is the ground under its middle, it goes right.

@warning_ignore("unused_signal")
signal leapt
@warning_ignore("unused_signal")
signal landed

@export var speed := 270.4
## px it keeps behind an old self, him it bites
@export var keeps := 40.0
## px from its place to the edge it leaps from
@export var leaps_at := 378.0
## s it crouches there first
@export var crouches := 0.3
@export var leap := Vector2(176.0, 56.0)
@export var leap_takes := 1.0
## px from its middle
@export var jaws := Rect2(6.0, -30.0, 24.0, 28.0)
@export var back: AnimatableBody2D
## heard as soon as it crouches
@export var claws: AudioStreamPlayer2D

var _goes_home := false

@onready var _fsm: FSM = $FSM
@onready var _floor: CollisionShape2D = back.get_child(0)


func _ready() -> void:
	_fsm.set_host(self)
	super()


func _physics_process(delta: float) -> void:
	if _goes_home and not carries():
		reset()
	super(delta)
	if prey() == null and back.position != Vector2.ZERO:
		# soon it lies at home again, he had better get off it
		body.position.x = 1.0 if body.position.x <= 0.0 else -1.0
	if _dark > wakes and not is_asleep() and Rect2(back.global_position + jaws.position, jaws.size).intersects(_player.body_rect()) and not carries():
		_player.die()


func is_asleep() -> bool:
	return super() or prey() == null


func seen_at() -> Rect2:
	return Rect2(back.global_position + Vector2(-24.0, -29.0), Vector2(48.0, 29.0))


## null when nobody runs before it
func prey() -> Node2D:
	if not stage.cast.knows_anyone():
		return _player
	var first := stage.cast.puppets[0]
	return null if first.is_held else first


func stir(delta: float) -> float:
	if carries():
		return 0.0
	var before := back.position
	_fsm.step(delta)
	return back.position.distance_to(before) / delta


## px from its place
func far() -> float:
	var hunted := prey()
	return hunted.global_position.x - global_position.x - (0.0 if hunted == _player else keeps)


func carries() -> bool:
	var feet := _player.body_rect().end.y
	var size := (_floor.shape as RectangleShape2D).size
	return absf(feet - _floor.global_position.y + size.y * 0.5) < 4.0 \
			and absf(_player.global_position.x - _floor.global_position.x) < (size.x + _player.body_rect().size.x) * 0.5


func go_back() -> void:
	_goes_home = true


func reset() -> void:
	_goes_home = false
	back.position = Vector2.ZERO
	_fsm.change_state_to_default()
	super()
	back.reset_physics_interpolation()
