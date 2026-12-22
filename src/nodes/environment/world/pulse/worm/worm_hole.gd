class_name WormHole
extends Sprite2D
## the flesh round a road's end, it swells before a head comes through

signal strained

## px a head is still behind it
const FEELS := 48.0
const SWOLLEN := Vector2(1.3, 1.16)
const STIFFNESS := 420.0
const DAMPING := 17.0

@export var road: WormRoad

var _place := 0.0
var _swell := 0.0
var _speed := 0.0
var _was_full := false


func _ready() -> void:
	# after the worms
	process_physics_priority = -2
	(func() -> void: _place = road.distance_of(global_position)).call_deferred()


func _physics_process(delta: float) -> void:
	if not road.is_awake():
		return
	var is_full := road.is_held(_place - FEELS, _place)
	if is_full and not _was_full:
		strained.emit()
	_was_full = is_full
	_speed += ((float(is_full) - _swell) * STIFFNESS - _speed * DAMPING) * delta
	_swell += _speed * delta
	scale = Vector2.ONE.lerp(SWOLLEN, _swell)
