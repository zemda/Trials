class_name CarriesLight
extends Node2D
## Somebody walks along outside and holds a hand before the light: it stands wherever the one light of the beast shines from.

## px from one step to the next
const STEP := 132.0
## px/s at which the arm leans as far as it does
const HURRY := 240.0
const FOLLOWS := 3.0

@export var light: LightBehind
## y of the light in the world
@export var height := -186.0
@export var rises := 5.0
## rad
@export var leans := 0.09

var _lamp: BellyLight
var _x := 0.0
var _way := 0.0
var _lean := 0.0

@onready var _plane := get_viewport() as VistaPlane
@onready var _arm: Node2D = $Forearm


func _ready() -> void:
	var region := (_plane.get_parent() as Vista).region
	for each: BellyLight in LevelManager.of(self).find_children("*", "BellyLight", true, false):
		if region.has_point(each.get_global_rect().get_center()):
			_lamp = each
			_x = _lamp.shines_at().x


func _process(delta: float) -> void:
	var went := _lamp.shines_at().x - _x
	_x += went
	_way += absf(went)
	var pull := clampf(went / maxf(delta, 0.001) / HURRY, -1.0, 1.0)
	_lean = lerpf(_lean, pull * leans, 1.0 - exp(-FOLLOWS * delta))
	light.at = Vector2(_x, height - rises * absf(sin(_way / STEP * PI)))
	position = _plane.behind(light.at)
	rotation = -0.3 * _lean
	_arm.rotation = _lean
