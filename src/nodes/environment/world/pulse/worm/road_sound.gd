class_name RoadSound
extends SoundLoop
## sounds while a worm is on this stretch of a road

const NEAR := 6.0
const BACK := 48.0

@export var road: WormRoad
## px to both sides
@export var half := 8.0
## it goes along with him and sounds only while he stands on the worm
@export var under_him := false

var _at := 0.0

@onready var _player: Player = GameManager.get_player()


func _ready() -> void:
	super()
	_at = road.distance_of(global_position)


func _physics_process(_delta: float) -> void:
	if not road.is_awake():
		turn(false)
		return
	if under_him:
		global_position = _player.global_position
		_at = road.distance_of(global_position)
	turn(road.is_held(_at - half, _at + half) and (not under_him or _stands_on_it()))


func _stands_on_it() -> bool:
	return _player.is_on_floor() and absf(_player.body_rect().end.y + BACK - road.place_at(_at).y) < NEAR
