extends Node2D

const CHIP_TEXTURE := preload("res://assets/sprites/world/hook_point/hook_point_chip.svg")
const HEIGHT := 5
const CAP_WIDTH := 3
const PIECE_LENGTH := 10
const CHIPS := 7
const GRAVITY := 700.0
const LIFETIME := 0.8
const FADE_TIME := 0.3
const CRACK_TIME := 0.06
const FLASH_TIME := 0.16

var _pieces: Array[Sprite2D] = []
var _velocities: Array[Vector2] = []
var _spins: Array[float] = []
var _glow: ColorRect
var _time := 0.0
var _gravity := Vector2.ZERO
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	z_index = 1


func setup(rail: Texture2D, cap: Texture2D, width: int, glow_material: ShaderMaterial) -> void:
	_rng.seed = hash(global_position)
	_gravity = global_transform.basis_xform_inv(Vector2(0.0, GRAVITY))
	var middle := width * 0.5
	var x := 0
	while x < width:
		var length := mini(PIECE_LENGTH + _rng.randi_range(-2, 2), width - x)
		var piece := _add_piece(rail, Rect2(x, 0, length, HEIGHT), Vector2(x, 0))
		_launch(piece, (x + length * 0.5 - middle) / maxf(middle, 1.0))
		x += length
	for side in [0, 1]:
		var piece := _add_piece(cap, Rect2(0, 0, CAP_WIDTH, HEIGHT), Vector2(0 if side == 0 else width - CAP_WIDTH, 0))
		piece.flip_h = side == 1
		_launch(piece, -1.0 if side == 0 else 1.0)
	for i in CHIPS:
		var chip := _add_piece(CHIP_TEXTURE, Rect2(0, 0, 2, 2), Vector2(_rng.randf_range(0, width), HEIGHT - 2))
		_velocities[-1] = Vector2(_rng.randf_range(-70, 70), _rng.randf_range(10, 90))
		_spins[-1] = 0.0
		chip.modulate = Color(1, 1, 1, 0.9)
	_glow = ColorRect.new()
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.material = glow_material
	_glow.position = Vector2(0, HEIGHT - 1)
	_glow.size = Vector2(width, HEIGHT)
	glow_material.set_shader_parameter("flash", 1.0)
	glow_material.set_shader_parameter("warning", 1.0)
	glow_material.set_shader_parameter("highlight", 0.0)
	add_child(_glow)


func _add_piece(texture: Texture2D, region: Rect2, at: Vector2) -> Sprite2D:
	var piece := Sprite2D.new()
	piece.texture = texture
	piece.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	piece.region_enabled = true
	piece.region_rect = region
	piece.centered = false
	piece.offset = -(region.size * 0.5).round()
	piece.position = at - piece.offset
	add_child(piece)
	_pieces.append(piece)
	_velocities.append(Vector2.ZERO)
	_spins.append(0.0)
	return piece


func _launch(piece: Sprite2D, side: float) -> void:
	var index := _pieces.find(piece)
	_velocities[index] = Vector2(side * _rng.randf_range(20, 45), _rng.randf_range(5, 30))
	_spins[index] = side * _rng.randf_range(4.0, 9.0)


func _process(delta: float) -> void:
	_time += delta
	if _time >= LIFETIME:
		queue_free()
		return
	if _time > CRACK_TIME:
		for i in _pieces.size():
			_velocities[i] += _gravity * delta
			_pieces[i].position += _velocities[i] * delta
			_pieces[i].rotation += _spins[i] * delta
	modulate.a = clampf((LIFETIME - _time) / FADE_TIME, 0.0, 1.0)
	var flash := clampf(1.0 - _time / FLASH_TIME, 0.0, 1.0)
	_glow.material.set_shader_parameter("flash", flash)
	_glow.visible = flash > 0.0
