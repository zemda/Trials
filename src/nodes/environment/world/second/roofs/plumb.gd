class_name Plumb
extends Node2D
## something on a chain in a house that turns: it stays plumb, comes late when the house tips and swings out after it
## its origin is the hook, its house moves it

## seconds until a swing is down to a third
const CALMS := 0.8
## px over the middle of the house from which a hook drags its chain behind in full
const HIGH := 110.0
const LEAST := 0.0005

## px of chain
@export var long := 60.0
## px it reaches down from the end of its chain
@export var high := 22.0
## px of the house it cannot leave
@export var room := Rect2(-160.0, -160.0, 320.0, 320.0)
## degrees it swings in the air anyway, and the seconds that takes
@export var sways := 3.5
@export var takes := 2.1
## degrees it lags behind when the house has tipped
@export var lags := 40.0
## seconds it has been swinging when it is first seen
@export var before := 0.0

## px of the house
var place := Vector2.ZERO

var _lag := 0.0
var _tipped_at := INF

@onready var _chain: Line2D = $Chain
@onready var _thing: Node2D = $Thing


func hang(turned: float, seconds: float) -> void:
	var swing := deg_to_rad(sways) * sin(TAU * (seconds + before) / takes)
	var share := fposmod(turned / (PI / 2.0) + LEAST, 1.0) - LEAST
	if share > LEAST:
		_lag = deg_to_rad(lags) * share * clampf(-position.rotated(turned).y / HIGH, -1.0, 1.0)
		_tipped_at = seconds
		swing += _lag
	elif seconds >= _tipped_at:
		var since := seconds - _tipped_at
		swing += _lag * exp(-since / CALMS) * cos(TAU * since / takes)
	var foot := Vector2.DOWN.rotated(-turned) * high
	var free := position + Vector2.DOWN.rotated(swing - turned) * long
	place = free.clamp(room.position - foot.min(Vector2.ZERO), room.end - foot.max(Vector2.ZERO))
	_thing.position = place - position
	_thing.rotation = swing - turned
	_chain.set_point_position(1, _thing.position)
