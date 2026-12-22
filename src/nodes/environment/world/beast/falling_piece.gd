class_name FallingPiece
extends AnimatableBody2D
## One piece of a falling floor. Where it is follows from the time since the step on it.

const TILE := 16.0
const THICK := 8.0
const FEET := 3.0
const TOUCHES := 5.0
const GRAVITY := 980.0
## seconds it takes to go under, and to be out of sight where nothing catches it
const SINKS := 0.35
const SINKS_BY := 26.0
const OUT_OF_SIGHT := 1.1
const WHOLE := -1.0

var row: FallingFloor

var _since := WHOLE
var _is_wanted_back := false
var _lands_after := 0.0
var _shape := CollisionShape2D.new()
var _home := Vector2.ZERO


func _ready() -> void:
	# after the puppets, before him
	process_physics_priority = -5
	collision_layer = 64
	collision_mask = 0
	sync_to_physics = false
	_lands_after = row.breaks_after + sqrt(2.0 * row.falls / GRAVITY)
	var box := RectangleShape2D.new()
	box.size = Vector2(row.piece_length * TILE, THICK)
	_shape.shape = box
	_shape.one_way_collision = true
	_shape.one_way_collision_margin = 10.0
	add_child(_shape)
	row.house.went_back.connect(_be_whole)
	row.house.stage.cast.round_began.connect(func() -> void: _is_wanted_back = true)
	_be_whole()


func _physics_process(delta: float) -> void:
	if _since == WHOLE:
		if _is_stepped_on():
			_since = 0.0
			_is_wanted_back = false
		return
	_since += delta
	if _is_gone():
		_shape.disabled = true
		visible = false
		if _is_wanted_back:
			_be_whole()
		return
	global_position = _home + Vector2(0.0, _fallen())
	queue_redraw()


func _be_whole() -> void:
	_since = WHOLE
	_is_wanted_back = false
	_home = row.global_transform * Vector2(position.x, 0.0)
	global_position = _home
	var middle := _home + Vector2(row.piece_length * TILE, THICK * (-1.0 if row.house.is_turned else 1.0)) / 2.0
	_shape.global_transform = Transform2D(0.0, middle)
	# a death puts it back in the middle of a physics step
	_shape.set_deferred(&"disabled", false)
	visible = true
	reset_physics_interpolation()
	queue_redraw()


func _fallen() -> float:
	var time := maxf(_since - row.breaks_after, 0.0)
	var way := GRAVITY * time * time / 2.0
	if not row.house.is_turned:
		return way
	return minf(way, row.falls) + SINKS_BY * smoothstep(0.0, SINKS, _since - _lands_after - row.floats_for)


func _is_gone() -> bool:
	return _since > (_lands_after + row.floats_for + SINKS if row.house.is_turned else row.breaks_after + OUT_OF_SIGHT)


func _is_stepped_on() -> bool:
	var stage := row.house.stage
	if not row.house.is_turned:
		return stage.player.is_on_floor() and _is_at(stage.player.global_position + Vector2(0.0, FEET))
	for puppet in stage.cast.puppets:
		if puppet.is_on_its_feet() and _is_at(puppet.global_position - Vector2(0.0, FEET)):
			return true
	return false


func _is_at(soles: Vector2) -> bool:
	return absf(soles.y - _home.y) < TOUCHES and soles.x >= _home.x and soles.x < _home.x + row.piece_length * TILE


func _draw() -> void:
	var shake := 1.5 * sin(_since * 90.0) if _since >= 0.0 and _since < row.breaks_after else 0.0
	var piece := Rect2(1.0, shake, row.piece_length * TILE - 2.0, THICK)
	draw_rect(piece, Color(0.75, 0.42, 0.3) if _since >= 0.0 else Color(0.5, 0.4, 0.34))
	draw_rect(piece, Color(0.95, 0.75, 0.6), false, 1.0)
