class_name WornDeck
extends WreckPiece
## carries him once and gives way when he leaves it, a second given back in time mends it

const NEVER := RoomClock.FOREVER
const SAG := 0.09
const FOLD := 0.5
## seconds after which it is out of sight
const GONE := 2.0

## seconds of air it still holds
@export var holds := 0.5
## px per second squared
@export var fall := 900.0

var _ticks := 0
var _left_at := NEVER

@onready var _left: Node2D = $Left
@onready var _right: Node2D = $Right
@onready var _creak: AudioStreamPlayer2D = $Creak
@onready var _snap: AudioStreamPlayer2D = $Snap


func _ready() -> void:
	super()
	WorldLaw.of(self).flow_changed.connect(_on_flow_changed)


func follow(ticks: int) -> void:
	var was := _fallen(_ticks)
	if ticks < _ticks and _fallen(ticks) == 0.0:
		_left_at = NEVER
	elif _ticks == _left_at and ticks > _ticks:
		_creak.play()
	_ticks = ticks
	super(ticks)
	var age := _fallen(ticks)
	_left.rotation = SAG + FOLD * age
	_right.rotation = -_left.rotation
	if was == 0.0 and age > 0.0:
		_snap.play()


func position_at(ticks: int) -> Vector2:
	return super(ticks) + Vector2.DOWN * fall / 2.0 * _fallen(ticks) ** 2


func _fallen(ticks: int) -> float:
	return clampf(RoomClock.seconds(ticks - _left_at) - holds, 0.0, GONE)


func _on_flow_changed(flow: int) -> void:
	var player := GameManager.get_player()
	if flow == 0 and _left_at == NEVER and not player.is_dead and carries(player.body_rect()):
		_left_at = clock.ticks
