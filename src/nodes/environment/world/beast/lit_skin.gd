class_name LitSkin
extends StaticBody2D
## A skin over a hole, from its left end. The light draws it tight and there it bears him, in the dark it hangs and he falls through.

const TILE := 16.0
const THICK := 6.0
## px, how far down it is drawn
const HANGS := 56.0
## px, less than this of it does not bear him
const LEAST := 6.0

@export var house: TurnedSet
@export var light: BellyLight
## tiles
@export var length := 14

## at x it bears him now, or no longer
signal tightened(at: Vector2)
signal gave(at: Vector2)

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
	# it sags either way up
	house.hung.connect(func(turned_over: bool) -> void: _skin.scale.y = -1.0 if turned_over else 1.0)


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
		(tightened if is_firm else gave).emit(Vector2((from + to) / 2.0, global_position.y))
	if is_firm:
		_box.size = Vector2(to - from, THICK)
		_shape.global_transform = Transform2D(0.0, Vector2((from + to) / 2.0, global_position.y + THICK / 2.0))


func _cut_skin() -> void:
	var end := length * TILE
	_skin.polygon = PackedVector2Array([Vector2.ZERO, Vector2(end, 0.0), Vector2(end, HANGS), Vector2(0.0, HANGS)])
