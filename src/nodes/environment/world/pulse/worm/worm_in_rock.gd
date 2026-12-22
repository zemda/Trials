class_name WormInRock
extends Node2D
## where a road goes through rock its plates show through the hide, one after the other

const TILE := 16.0
const FADES := 40.0
const TURNS := 4.0

@export var road: WormRoad
@export var picture: Texture2D
## where the road goes into the rock and where it comes out, in tiles from the road
@export var into := Vector2.ZERO
@export var out_of := Vector2.ZERO

var _from := 0.0
var _to := 0.0
var _shown := 0
var _plates: Array[Sprite2D] = []

@onready var _sound: SoundLoop = $Sound


func _ready() -> void:
	_from = road.distance_of(road.to_global(into * TILE))
	_to = road.distance_of(road.to_global(out_of * TILE))
	for i in ceili((_to - _from) / TILE):
		var plate := Sprite2D.new()
		plate.texture = picture
		plate.use_parent_material = true
		plate.visible = false
		add_child(plate)
		_plates.append(plate)


func _process(_delta: float) -> void:
	if not road.is_awake() and _shown == 0:
		return
	var before := _shown
	_shown = 0
	for i in road.get_child_count():
		var worm := road.get_child(i) as Worm
		if worm != null and not worm.is_gone():
			_show(worm)
	for i in range(_shown, before):
		_plates[i].visible = false
	_sound.turn(_shown > 0)
	if _shown > 0:
		_sound.position = _plates[0].position


func _show(worm: Worm) -> void:
	var at := worm.front - TILE * (ceilf(maxf(worm.front - _to, 0.0) / TILE) + 0.5)
	while at > maxf(worm.back(), _from) and _shown < _plates.size():
		var plate := _plates[_shown]
		plate.visible = true
		plate.global_position = road.place_at(at)
		plate.rotation = (road.place_at(at + TURNS) - road.place_at(at - TURNS)).angle()
		plate.modulate.a = clampf(minf(at - _from, _to - at) / FADES, 0.0, 1.0)
		at -= TILE
		_shown += 1
