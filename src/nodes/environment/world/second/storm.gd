class_name Storm
extends Node2D
## how the law feels: rain, light and sound go on while time runs, stop when it does and turn round with it

const RISE := 0.07
const FALL := 0.13
const RING_SPEED := 900.0
const RING_TIME := 0.32
const RING_LIGHT := 0.22
const RAIN := preload("res://assets/shaders/second/rain.gdshader")
const HUSH := preload("res://assets/shaders/second/hush.gdshader")
## behind everything that can be stood on, so a world that waits is easier to read than one that moves
const SKY_Z := -4
## the pool of light swells with every heartbeat in the sound of the standing world
const BEAT_FIRST := 0.15
const BEAT_EVERY := 1.2
const BEAT_FADE := 5.0
const POOL := 230.0
const POOL_SWELL := 34.0

var _law: WorldLaw
var _time: AirTime
var _player: Player:
	get:
		return GameManager.get_player()
var _flow := 0.0
var _still_for := INF
var _heard := 0
var _ring_age := RING_TIME
var _rain := ViewQuad.new(RAIN)
var _hush := ViewQuad.new(HUSH)

@onready var _roar: AudioStreamPlayer = $Roar
@onready var _hum: AudioStreamPlayer = $Hum
@onready var _shut: AudioStreamPlayer = $Shut
@onready var _back: AudioStreamPlayer = $Back


func _ready() -> void:
	for quad: ViewQuad in [_hush, _rain]:
		quad.z_index = SKY_Z
		add_child(quad)
	_law = WorldLaw.of(self)
	_time = AirTime.of(self)
	_law.felt.connect(_turn)
	_roar.play()
	_roar.stream_paused = true
	_hum.play()
	_show()


func _process(delta: float) -> void:
	_still_for = 0.0 if _law.flow != 0 else _still_for + delta
	_flow = move_toward(_flow, absf(_heard), delta / (FALL if _heard == 0 else RISE))
	_ring_age += delta
	_show()


func _turn(flow: int) -> void:
	_heard = flow
	_roar.stream_paused = flow <= 0
	if flow == 0:
		_hum.play()
		_shut.play()
		return
	_hum.stop()
	_ring_age = 0.0
	_hush.shader_material().set_shader_parameter(&"ring_from", _player.global_position)
	if flow < 0:
		_back.play()


func _show() -> void:
	var rain := _rain.shader_material()
	rain.set_shader_parameter(&"clock", _time.seconds)
	rain.set_shader_parameter(&"flow", _flow)
	var hush := _hush.shader_material()
	hush.set_shader_parameter(&"hush", 1.0 - _flow)
	hush.set_shader_parameter(&"light_from", _player.global_position)
	hush.set_shader_parameter(&"light_outer", POOL + POOL_SWELL * _heartbeat())
	hush.set_shader_parameter(&"ring_radius", (_ring_age if _heard >= 0 else RING_TIME - _ring_age) * RING_SPEED)
	hush.set_shader_parameter(&"ring_light", RING_LIGHT * clampf(1.0 - _ring_age / RING_TIME, 0.0, 1.0))


func _heartbeat() -> float:
	var since := fposmod(_still_for - BEAT_FIRST, BEAT_EVERY)
	return exp(-since * BEAT_FADE) if _still_for > BEAT_FIRST and not is_inf(_still_for) else 0.0
