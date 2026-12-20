class_name RailHook
extends Node2D

enum Mode { CYCLE, RIDE }

const STOP_TEXTURE: Texture2D = preload("res://assets/sprites/world/rail_hook/rail_hook_stop.svg")
const JOINT_TEXTURE: Texture2D = preload("res://assets/sprites/world/rail_hook/rail_hook_joint.svg")
const RAIL_EDGE := Color(1.0, 1.0, 1.0)
const RAIL_CORE := Color(0.0, 0.0, 0.0)
const RAIL_WIDTH := 4.0
const RAIL_CORE_WIDTH := 2.0
const RIDE_ACCEL := 360.0
const WHEEL_STEP := 5.0
const IDLE_TINT := Color(0.55, 0.55, 0.55)
const CARRIAGE_HALF := 16.0

@export var points: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2(160.0, 0.0)])
@export var loop: bool = false
## CYCLE runs by itself, RIDE waits at the first corner, runs to the last while hooked and rolls back when let go
@export var mode: Mode = Mode.CYCLE
## Average speed in CYCLE, top speed in RIDE, px/s
@export_range(20.0, 600.0) var speed: float = 120.0
## Where in the cycle it starts, 0 to 1 (CYCLE only)
@export_range(0.0, 1.0) var phase: float = 0.0
@export var ease_ends: bool = true
@export_range(10.0, 600.0) var return_speed: float = 80.0
@export var active: bool = true:
	set(value):
		active = value
		if is_node_ready():
			_tint()
## Comma separated, empty leaves it to `active`
@export var channel: String = ""
## Colour and glyph index, -1 derives them from the channel
@export var symbol: int = -1

var _path: RoutePath
var _tick := 0
var _distance := 0.0
var _ride_speed := 0.0
var _anchors: Array[Area2D] = []
var _player: Player = null
var _input: SwitchInput = null
var _snap_active := false

@onready var _carriage: AnimatableBody2D = $Carriage
@onready var _underside: CollisionShape2D = $Carriage/Shape
@onready var _point: HookPoint = $Carriage/HookPoint
@onready var _body: Sprite2D = $Carriage/Body
@onready var _wheels: Array[Sprite2D] = [$Carriage/WheelLeft, $Carriage/WheelRight]


func _ready() -> void:
	process_physics_priority = -20
	MapKit.dress(_body, MapKit.RAIL_BODY)
	for wheel in _wheels:
		MapKit.dress(wheel, MapKit.RAIL_WHEEL)
	_point.add_to_group("ride_hook")
	_point.area_entered.connect(_on_area_entered)
	_point.area_exited.connect(_on_area_exited)
	_path = RoutePath.new(points if points.size() >= 2 else PackedVector2Array([Vector2.ZERO, Vector2.ZERO]), loop)
	_player = GameManager.get_player()
	if _player != null:
		_player.player_death.connect(restore)
	if channel != "":
		_input = SwitchInput.new(self)
		_input.channel = channel
		add_to_group("switch_driven")
		SwitchLink.bump()
		active = _input.wanted()
		_snap_active = _input.snapshot()
	reset()
	_tint()
	queue_redraw()


func _exit_tree() -> void:
	if _input != null:
		SwitchLink.bump()
	if _player != null and is_instance_valid(_player) and _player.player_death.is_connected(restore):
		_player.player_death.disconnect(restore)


func set_active(value: bool) -> void:
	active = value


func take_snapshot() -> void:
	if _input != null:
		_snap_active = _input.snapshot()


func restore() -> void:
	if _input != null:
		active = _snap_active
	reset()


func cable_anchor() -> Vector2:
	return to_global(_path.corners[0])


func reset() -> void:
	_tick = 0
	_ride_speed = 0.0
	_anchors.clear()
	_underside.set_deferred("disabled", true)
	_distance = distance_at(0) if mode == Mode.CYCLE else 0.0
	_place()
	_carriage.reset_physics_interpolation()


func route_length() -> float:
	return _path.total


func tick() -> int:
	return _tick


func travelled() -> float:
	return _distance


func ride_speed() -> float:
	return _ride_speed


func cycle_seconds() -> float:
	if speed <= 0.0 or _path.total <= 0.0:
		return 0.0
	return _path.cycle_length() / speed


func is_ridden() -> bool:
	for anchor in _anchors:
		if is_instance_valid(anchor) and not anchor.is_queued_for_deletion():
			return true
	return false


func carriage_position() -> Vector2:
	return _carriage.global_position


func hook_point() -> HookPoint:
	return _point


func distance_at(ticks: int) -> float:
	var cycle := cycle_seconds() * Engine.physics_ticks_per_second
	if cycle <= 0.0:
		return 0.0
	var c := fposmod(phase + ticks / cycle, 1.0)
	if loop:
		return c * _path.total
	var u := c * 2.0 if c < 0.5 else 2.0 - c * 2.0
	return _path.total * (0.5 - 0.5 * cos(PI * u)) if ease_ends else _path.total * u


func point_at(distance: float) -> Vector2:
	return _path.point_at(distance)


func _physics_process(delta: float) -> void:
	if _player == null or _player.is_dead:
		return
	if _input != null and _input.wanted() != active:
		active = not active
	var ridden := is_ridden()
	if _underside.disabled == ridden:
		_underside.disabled = not ridden
	if not active:
		return
	if mode == Mode.RIDE:
		_ride(delta)
	else:
		_tick += 1
		_distance = distance_at(_tick)
	_place()


func _ride(delta: float) -> void:
	var ridden := is_ridden()
	var target := _path.total if ridden else 0.0
	var top := speed if ridden else return_speed
	var left := target - _distance
	var limit := minf(top, sqrt(2.0 * RIDE_ACCEL * absf(left)))
	_ride_speed = move_toward(_ride_speed, signf(left) * limit, RIDE_ACCEL * delta)
	_distance = clampf(_distance + _ride_speed * delta, 0.0, _path.total)
	if (_distance == 0.0 and _ride_speed < 0.0) or (_distance == _path.total and _ride_speed > 0.0):
		_ride_speed = 0.0


func _place() -> void:
	_carriage.position = point_at(_distance)
	var frame := posmod(floori(_distance / WHEEL_STEP), 2)
	for wheel in _wheels:
		wheel.frame = frame


func _tint() -> void:
	_body.modulate = Color.WHITE if active else IDLE_TINT


func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("grapple_anchor") and not _anchors.has(area):
		_anchors.append(area)


func _on_area_exited(area: Area2D) -> void:
	_anchors.erase(area)


func _draw() -> void:
	var route := _path.corners
	if route.size() < 2:
		return
	var line := route.duplicate()
	if loop:
		line.append(route[0])
	draw_polyline(line, RAIL_EDGE, RAIL_WIDTH)
	draw_polyline(line, RAIL_CORE, RAIL_CORE_WIDTH)
	var corners := route.duplicate()
	if not loop:
		corners = corners.slice(1, corners.size() - 1)
		for end in [[route[0], route[1]], [route[-1], route[-2]]]:
			_draw_stop(end[0], end[1])
	for corner in corners:
		draw_texture(JOINT_TEXTURE, (corner - JOINT_TEXTURE.get_size() / 2.0).round())


# bumper sits past the turn so the carriage never hides it
func _draw_stop(end: Vector2, inner: Vector2) -> void:
	var out := (end - inner).normalized() if end != inner else Vector2.RIGHT
	var stop := (end + out * (CARRIAGE_HALF + STOP_TEXTURE.get_width() / 2.0)).round()
	draw_line(end, stop, RAIL_EDGE, RAIL_WIDTH)
	draw_line(end, stop, RAIL_CORE, RAIL_CORE_WIDTH)
	draw_set_transform(stop, out.angle())
	draw_texture(STOP_TEXTURE, -(STOP_TEXTURE.get_size() / 2.0).round())
	draw_set_transform(Vector2.ZERO)
