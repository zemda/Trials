class_name OpenAir
extends RefCounted
## the room round a place, between floor and ceiling and the walls. it feels for them one after the other, one a tick

const WAYS: PackedVector2Array = [Vector2.DOWN, Vector2.LEFT, Vector2.UP, Vector2.RIGHT]

var from := -Vector2.INF
var to := Vector2.INF

## how far it feels, how far it keeps off what it finds, and half of how flat it can get (px)
var _far := 0.0
var _off := 0.0
var _least := 0.0


func _init(far: float, off: float, least: float) -> void:
	_far = far
	_off = off
	_least = least


func feel(tick: int, place: Vector2, probe: TerrainProbe) -> void:
	var way := tick % WAYS.size()
	var found := probe.cast(place, place + WAYS[way] * _far)
	var room := INF if found == null else maxf(absf((found.point - place).dot(WAYS[way])) - _off, _least)
	match way:
		0: to.y = place.y + room
		1: from.x = place.x - room
		2: from.y = place.y - room
		3: to.x = place.x + room


func feel_all(place: Vector2, probe: TerrainProbe) -> void:
	for way in WAYS.size():
		feel(way, place, probe)
