class_name Lightning
extends WreckPiece
## stands while its JumpClock rests, goes out at the take-off and strikes anew at the other end of its line

signal struck
## while it is out, how near the next strike is
signal charged(share: float)

var _layer := 0
var _ticks := 0
var _stands := true

@onready var _body := self as Node as CollisionObject2D
@onready var _look: Node2D = $Look


func _ready() -> void:
	_layer = _body.collision_layer
	super()


func follow(ticks: int) -> void:
	super(ticks)
	var stood := _stands
	_stands = counts_at(ticks)
	_look.visible = _stands
	_body.collision_layer = _layer if _stands else 0
	if not _stands:
		charged.emit((clock as JumpClock).waited_at(ticks))
	elif not stood and ticks > _ticks:
		struck.emit()
	_ticks = ticks


func position_at(ticks: int) -> Vector2:
	return _home + _route * ((clock as JumpClock).begun_at(ticks) % 2)


func last_tick() -> int:
	return RoomClock.FOREVER


func counts_at(ticks: int) -> bool:
	return (clock as JumpClock).waited_at(ticks) == 0.0
