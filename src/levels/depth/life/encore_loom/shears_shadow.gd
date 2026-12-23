class_name ShearsShadow
extends Node2D
## Somebody stands behind the cloth. As long as the shears of the room eat a thread his do the same.

@export var fingers: Node2D
@export var thumb: Node2D
@export_range(0.0, 45.0) var opens := 15.0
@export_range(0.0, 45.0) var shuts := 1.0
## px the shears of the room go from one bite of his to the next
@export var bite := 72.0
## px it sways
@export var sway := Vector2(5.0, 3.0)

var _shears: Node2D
var _seen := Vector2.ZERO
var _way := 0.0
var _clock := 0.0


func _ready() -> void:
	_shears = RoomThings.find(self, "ThreadShears")[0]
	_seen = _shears.global_position


func _process(delta: float) -> void:
	_clock += delta
	var moved := _shears.global_position.distance_to(_seen)
	_seen = _shears.global_position
	# further than that is the way back to the edge
	_way = _way + moved if moved < bite else 0.0
	var open := deg_to_rad(lerpf(shuts, opens, absf(cos(_way / bite * PI))) + 0.6 * sin(_clock * 0.8))
	fingers.rotation = -open
	thumb.rotation = open
	fingers.position = sway * Vector2(sin(_clock * 0.41), sin(_clock * 0.63))
	thumb.position = fingers.position
