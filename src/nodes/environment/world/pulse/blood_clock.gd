class_name BloodClock
extends FrontClock
## the time of the blood: every beat of his brings it nearer, and it never falls far behind him

## ticks it gains on each tick while it comes closer
const RUSH := 2

## tiles each beat of his brings it
@export var nearer := 3.0
## tiles behind where he last stood beyond which it hurries
@export var farthest := 20.0

var _owed := 0
var _held := 0
## a throw or a jump does not drag it along
var _stood := Vector2.ZERO


func _ready() -> void:
	super()
	_stood = _player.global_position
	(get_tree().get_first_node_in_group(Heartbeat.GROUP) as Heartbeat).answered.connect(_on_answered)


## something is in its way for that many s
func hold(seconds: float) -> void:
	_held = roundi(seconds * Engine.physics_ticks_per_second)


func reset() -> void:
	super()
	_owed = 0
	_held = 0
	_stood = Vector2.INF


func _on_answered() -> void:
	var blood := _blood()
	if _area.has_point(_player.global_position):
		_owed += roundi(nearer / blood.speed * Engine.physics_ticks_per_second)


func _on_passed(by: int) -> void:
	if _held > 0:
		_held -= by
		return
	var rush := mini(_owed, RUSH)
	_owed -= rush
	var blood := _blood()
	if _player.is_on_floor() or _stood == Vector2.INF:
		_stood = _player.global_position
	if (_stood - blood.global_position).dot(Vector2.from_angle(blood.rotation)) > farthest * TILE:
		rush = RUSH
	super(by + rush)


func _blood() -> Wave:
	return pieces.front() as Node as Wave
