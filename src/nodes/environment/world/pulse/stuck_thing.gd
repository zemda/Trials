class_name StuckThing
extends Sprite2D
## sticks between the lips of a ring until a beat opens them, then it falls. Frame 1 is how it lies

signal landed

const GRAVITY := 980.0

@export var ring: MuscleRing
@export var fall := Vector2(0.0, 96.0)

var _from := Vector2.ZERO
var _speed := 0.0
var _fallen := 0.0


func _ready() -> void:
	_from = position
	add_to_group(LevelManager.RESETS)
	ring.turned.connect(_on_ring_turned)
	set_physics_process(false)


func reset() -> void:
	position = _from
	frame = 0
	_speed = 0.0
	_fallen = 0.0
	reset_physics_interpolation()
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	_speed += GRAVITY * delta
	_fallen = minf(_fallen + _speed * delta, fall.y)
	position = _from + fall * _fallen / fall.y
	if _fallen < fall.y:
		return
	frame = 1
	set_physics_process(false)
	landed.emit()


func _on_ring_turned(solid: bool) -> void:
	if not solid and frame == 0:
		set_physics_process(true)
