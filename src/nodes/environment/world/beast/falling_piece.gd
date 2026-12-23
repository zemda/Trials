class_name FallingPiece
extends AnimatableBody2D
## One piece of a falling floor. Where it is follows from the time since the step on it.

signal cracked
signal landed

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
const LOOKS := 3
## seconds after it has landed at which each look of the splinters is over
const FLIES: Array[float] = [0.04, 0.08, 0.14, 0.22, 0.33, 0.46, 0.62, 0.8]

var row: FallingFloor

var _since := WHOLE
var _is_wanted_back := false
var _lands_after := 0.0
var _home := Vector2.ZERO

@onready var _shape: CollisionShape2D = $Shape
@onready var _look: Sprite2D = $Look
@onready var _shade: Sprite2D = $Shade
@onready var _splinters: Sprite2D = $Splinters
@onready var _look_home := _look.position


func _ready() -> void:
	# after the puppets, before him
	process_physics_priority = -5
	_lands_after = row.breaks_after + sqrt(2.0 * row.falls / GRAVITY)
	var box := RectangleShape2D.new()
	box.size = Vector2(row.piece_length * TILE, THICK)
	_shape.shape = box
	_look.frame_coords.y = get_index() % LOOKS
	var cue := SoundCue.under(self, 1100.0)
	cracked.connect(cue.say.bind(&"crack"))
	landed.connect(cue.say.bind(&"tin"))
	row.house.went_back.connect(_be_whole)
	row.house.stage.cast.round_began.connect(func() -> void: _is_wanted_back = true)
	_be_whole()


func _physics_process(delta: float) -> void:
	if _since == WHOLE:
		if _is_stepped_on():
			_since = 0.0
			_look.frame_coords.x = 1
			_shade.visible = false
			cracked.emit()
			_is_wanted_back = false
		return
	_since += delta
	if row.house.is_turned and _since >= _lands_after and _since - delta < _lands_after:
		landed.emit()
	if _is_gone():
		_shape.disabled = true
		visible = false
		if _is_wanted_back:
			_be_whole()
		return
	global_position = _home + Vector2(0.0, _fallen())
	_look.position.y = _look_home.y + (1.5 * sin(_since * 90.0) if _since < row.breaks_after else 0.0)
	var look := FLIES.bsearch(_since - _lands_after)
	_splinters.visible = row.house.is_turned and _since >= _lands_after and look < FLIES.size()
	if _splinters.visible:
		_splinters.frame = look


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
	_look.frame_coords.x = 0
	_look.flip_v = row.house.is_turned
	_look.position = _look_home
	_shade.visible = row.house.is_turned
	_splinters.visible = false
	reset_physics_interpolation()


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
