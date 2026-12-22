class_name TowerFalls
extends Threshold
## the wave breaks the tower off while he leaves it: all he sees goes over with it, and lies when he is down

const TURN := preload("res://assets/shaders/second/lighthouse/07_turn.gdshader")
const OVER := PI / 2.0
## seconds it takes, and it rocks once when it has hit
const FALLS := 1.0
const ROCKS := 0.3
const REBOUND := 0.07
## a landing comes with the hit
const HASTE := 4.0
## the wave throws him, however he came, so he lands with the hit (px/s)
const THROWN := 360.0
const ROUND := 280.0
const WIDE := 2400.0

var _time := -1.0
var _was := Vector2.ZERO
var _at := Vector2.ZERO
var _copy := BackBufferCopy.new()
var _picture := ViewQuad.new(TURN)

@onready var _break: AudioStreamPlayer = $Break
@onready var _hit: AudioStreamPlayer = $Hit


func _ready() -> void:
	super()
	_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_copy.z_index = 1
	_copy.add_child(_picture)
	add_child(_copy)
	_copy.hide()


func take() -> void:
	# a chain he still holds would add its own speed
	_player.hook.let_go()
	_player.velocity = Vector2.UP * THROWN
	_time = 0.0
	_at = _player.global_position
	_break.play()
	# who has the shaking off gets the dark alone
	_copy.visible = GameOptions.screen_shake_enabled()
	await super()


func _physics_process(delta: float) -> void:
	super(delta)
	if _time < 0.0:
		return
	var is_down := _is_out() and _player.is_on_floor() and _time < FALLS
	_was = _at
	_at = _player.global_position
	var before := _time
	_time += delta * (HASTE if is_down else 1.0)
	if before < FALLS and _time >= FALLS:
		_player.camera.shake(8.0, 0.45)
		_hit.play()
	if _time > FALLS + ROCKS or _player.is_dead:
		_time = -1.0
		_copy.hide()


func _process(_delta: float) -> void:
	if _time < 0.0:
		return
	var paint := _picture.shader_material()
	var rocking := clampf((_time - FALLS) / ROCKS, 0.0, 1.0)
	paint.set_shader_parameter(&"around", _was.lerp(_at, Engine.get_physics_interpolation_fraction()) + Dark.CHEST)
	paint.set_shader_parameter(&"lean", _lean() - REBOUND * sin(PI * rocking) * (1.0 - rocking))
	paint.set_shader_parameter(&"lit", lerpf(ROUND, WIDE, maxf(1.0 - smoothstep(0.0, 0.14, _time), smoothstep(FALLS - 0.05, FALLS + 0.2, _time))))
	paint.set_shader_parameter(&"spray", maxf(1.0 - _time / 0.45, 1.0 - rocking if _time >= FALLS else 0.0))
	paint.set_shader_parameter(&"drift", Vector2.UP if _is_out() else Vector2(0.97, 0.24))
	paint.set_shader_parameter(&"clock", _time)


func _lean() -> float:
	var gone := minf(_time / FALLS, 1.0)
	return OVER * gone * gone - (OVER if _is_out() else 0.0)


func _is_out() -> bool:
	var way := way_out * TILE
	return (_player.global_position - global_position).dot(way) > way.length_squared() / 2.0
