class_name LitSkin
extends StaticBody2D
## A skin over a hole, from its left end. The light draws it tight and there it bears him, in the dark it hangs and he falls through.

const TILE := 16.0
const THICK := 6.0
const STEP := 8.0
## px, less than this of it does not bear him
const LEAST := 6.0

@export var house: TurnedSet
@export var light: BellyLight
## tiles
@export var length := 14

var _box := RectangleShape2D.new()
var _bright := Vector2.ZERO
var _before := Vector2.ZERO

@onready var _shape: CollisionShape2D = $Shape
@onready var _skin: Polygon2D = $Skin
@onready var _look: ShaderMaterial = _skin.material


func _ready() -> void:
	# after the light, before him
	process_physics_priority = -5
	_shape.shape = _box
	_shape.disabled = true
	_look.set_shader_parameter(&"length", length * TILE)
	_cut_skin()
	house.went_back.connect(_set_back)


func _set_back() -> void:
	_bright = light.bright()
	_before = _bright
	_be_firm()


func _physics_process(_delta: float) -> void:
	_before = _bright
	_bright = light.bright()
	_be_firm()


func _process(_delta: float) -> void:
	var now := _before.lerp(_bright, Engine.get_physics_interpolation_fraction())
	_look.set_shader_parameter(&"bright", now - Vector2.ONE * global_position.x)


func _be_firm() -> void:
	var from := maxf(_bright.x, global_position.x)
	var to := minf(_bright.y, global_position.x + length * TILE)
	var is_firm := house.is_turned and to - from >= LEAST
	if _shape.disabled == is_firm:
		_shape.set_deferred(&"disabled", not is_firm)
	if is_firm:
		_box.size = Vector2(to - from, THICK)
		_shape.global_transform = Transform2D(0.0, Vector2((from + to) / 2.0, global_position.y + THICK / 2.0))


func _cut_skin() -> void:
	var upper := PackedVector2Array()
	var lower := PackedVector2Array()
	for i in int(length * TILE / STEP) + 1:
		upper.append(Vector2(i * STEP, 0.0))
		lower.append(Vector2(i * STEP, THICK))
	lower.reverse()
	_skin.polygon = upper + lower
	_skin.uv = _skin.polygon
