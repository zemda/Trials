@tool
class_name WovenHouse
extends AnimatableBody2D
## A house out of thread that walks over the cloth. Its roof carries, else one goes through it. Its place is its lower left end.

@export_range(2.0, 12.0) var tiles := 6.0:
	set(value):
		tiles = value
		_fit()
@export_range(2.0, 7.0) var height := 3.5:
	set(value):
		height = value
		_fit()
@export var look: Texture2D:
	set(value):
		look = value
		_fit()
## px of a step
@export var step := 26.0

var _foot := 0

@onready var _body: Sprite2D = $Body
@onready var _edge: NinePatchRect = $Edge
@onready var _shape: CollisionShape2D = $Roof
@onready var _cue: SoundCue = $Cue
@onready var _legs: Array[Sprite2D] = [$Leg1, $Leg2, $Leg3, $Leg4]


func _ready() -> void:
	_fit()


func walk_to(x: float) -> void:
	var foot := floori(x / (step * 2.0))
	if foot != _foot:
		_foot = foot
		_cue.say(&"thud", 0.15)
	position.x = x
	for i in 4:
		_legs[i].rotation = 0.5 * sin(TAU * (x / (step * 2.0) + i * 0.5))


func _fit() -> void:
	if not is_node_ready():
		return
	var box := RectangleShape2D.new()
	box.size = Vector2(tiles * 16.0, 4.0)
	_shape.shape = box
	_shape.position = Vector2(tiles * 8.0, 2.0 - height * 16.0)
	_edge.position = Vector2(0.0, -height * 16.0)
	_edge.size = box.size / _edge.scale
	_body.texture = look
	_body.position = Vector2(0.0, -height * 16.0)
	for i in 4:
		_legs[i].position = Vector2(tiles * 16.0 * (0.16 + 0.68 * i / 3.0), -14.0)
