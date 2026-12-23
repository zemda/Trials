class_name LampLight
extends ScreenQuad
## His lamps on the city behind him, what none of them falls on lies in the dark.

const SHADER := preload("res://assets/shaders/stone/lamp_light.gdshader")
const LAMPS := &"lamps"
## as many as the shaders know, the rest of them is out
const MOST := 4
## as in lamps.gdshaderinc, with the soft edge
const SLIT := 60.0
const OPENS := 0.9
const BEHIND := 50.0

## what else they light
@export var stones: Array[ShaderMaterial]
## s a lamp needs to come round with him
@export_range(0.01, 1.0) var sweep := 0.12

var _gaze: PlayerGaze
# every lamp there is, and those that shine
var _lamps := PackedVector4Array()
var _shining := PackedVector4Array()


func build(_context: DepthContext) -> void:
	# a light throws no shadow
	visibility_layer = PlayShapes.SHADOWLESS
	shader_material.shader = SHADER
	_gaze = PlayerGaze.of(self)
	_lamps.resize(1)
	_shining.resize(MOST)
	_show()


func _process(delta: float) -> void:
	if _gaze == null:
		return
	if _gaze is ManyEyes:
		var lights := (_gaze as ManyEyes).lamps()
		_lamps.resize(lights.size())
		for i in lights.size():
			var light := lights[i]
			_turn(i, light.global_position, light.scale.x, light.visible, delta)
	else:
		_turn(0, _gaze.eyes(), _gaze.light_side, true, delta)
	_show()


## whether light falls less than around px beside this point
func falls_on(point: Vector2, around: float) -> bool:
	for lamp in _lamps:
		if lamp.w == 0.0:
			continue
		var ahead := (point.x - lamp.x) * signf(lamp.z)
		if ahead > -BEHIND - around and absf(point.y - lamp.y) < SLIT + around + OPENS * maxf(ahead, 0.0):
			return true
	return false


func _turn(i: int, eyes: Vector2, side: float, is_on: bool, delta: float) -> void:
	var before := _lamps[i]
	var way := move_toward(before.z, side, delta * 2.0 / sweep) if before.w > 0.0 else side
	_lamps[i] = Vector4(eyes.x, eyes.y, way, move_toward(before.w, float(is_on), delta / sweep))


func _show() -> void:
	_shining.fill(Vector4.ZERO)
	var on := 0
	for lamp in _lamps:
		if lamp.w > 0.0 and on < MOST:
			_shining[on] = lamp
			on += 1
	shader_material.set_shader_parameter(LAMPS, _shining)
	for stone in stones:
		stone.set_shader_parameter(LAMPS, _shining)
