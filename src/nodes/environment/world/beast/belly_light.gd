class_name BellyLight
extends ColorRect
## The one light of the beast. In the take it wanders over the ceiling he will walk on, then it is dark but for a shaft round his old self.

@export var house: TurnedSet
## px from the middle of the light to where it ends, and how soft
@export var reach := 144.0
@export var soft := 40.0
@export_range(0.0, 1.0) var dark := 0.97
@export_group("In the take")
@export_range(0.0, 1.0) var dusk := 0.45
@export var spot := 72.0
## x it wanders between, px/s
@export var wanders := Vector2(224.0, 752.0)
@export var pace := 110.0
## y of what it shows
@export var shows := 0.0

const FOLLOWS := 9.0
## px of light he has of his own
const OWN := 26.0
const CHEST := Vector2(0.0, -13.0)

var _at := Vector2.ZERO
var _before := Vector2.ZERO
var _him := Vector2.ZERO
var _him_before := Vector2.ZERO
var _way := 0.0

@onready var _glass: ShaderMaterial = material
@onready var _lamp: Node2D = $Lamp


func _ready() -> void:
	house.went_back.connect(_set_back)
	_set_back()


## as it is drawn now
func shines_at() -> Vector2:
	return _before.lerp(_at, Engine.get_physics_interpolation_fraction())


## x from where to where it is bright
func bright() -> Vector2:
	var half := reach - soft / 2.0 if house.is_turned else spot
	return Vector2(_at.x - half, _at.x + half)


func _set_back() -> void:
	_way = 0.0
	_at = _aim()
	_before = _at
	_him = house.stage.player.global_position + CHEST
	_him_before = _him
	_glass.set_shader_parameter(&"dark", dark if house.is_turned else dusk)
	_glass.set_shader_parameter(&"reach", reach if house.is_turned else spot)
	_glass.set_shader_parameter(&"soft", soft)
	_glass.set_shader_parameter(&"own", OWN)
	_glass.set_shader_parameter(&"is_shaft", house.is_turned)


func _physics_process(delta: float) -> void:
	_way += pace * delta
	_before = _at
	_him_before = _him
	_him = house.stage.player.global_position + CHEST
	_at = _at.lerp(_aim(), 1.0 - exp(-FOLLOWS * delta)) if house.is_turned else _aim()
	_lamp.global_position = _at


func _process(_delta: float) -> void:
	_glass.set_shader_parameter(&"middle", shines_at() - global_position)
	_glass.set_shader_parameter(&"him", _him_before.lerp(_him, Engine.get_physics_interpolation_fraction()) - global_position)


func _aim() -> Vector2:
	if house.is_turned:
		return house.stage.cast.puppets[0].shown_at()
	return Vector2(wanders.x + pingpong(_way, wanders.y - wanders.x), shows)
