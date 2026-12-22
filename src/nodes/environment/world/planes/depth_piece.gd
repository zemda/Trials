class_name DepthPiece
extends WreckPiece
## flies out of the planes behind, can be touched only while it crosses yours, then leaves past the viewer

## seconds of air the white takes to go out before it stops counting
const EDGE_FADE := 0.3
const LEAVE := 0.45
## a longer step of time than this is another round, not a flight
const SKIP := 0.2

## seconds of air until it is on your plane
@export var arrives := 2.0
## how long it stays there
@export_range(0.3, 4.0) var stays := 0.9
## it comes again after this many seconds, 0 for never
@export var every := 0.0
## how long it is seen coming, never under 0.8
@export_range(0.8, 3.0) var approach := 1.2
## where it comes from, in tiles from its place on your plane
@export var source := Vector2(0.0, -4.0)

var _layer := 0
var _since := 0.0

@onready var _art: PlaneArt = $Art
@onready var _body := self as Node as CollisionObject2D


func _ready() -> void:
	_layer = _body.collision_layer
	_art.source = source * TILE
	super()


func follow(ticks: int) -> void:
	super(ticks)
	var since := _since_arrival(ticks)
	var here := _counts(since)
	_body.collision_layer = _layer if here else 0
	var was_seen := _art.visible and absf(since - _since) < SKIP
	_since = since
	_art.visible = since > -approach and since < stays + LEAVE
	_art.shadow.visible = _art.visible
	if not _art.visible:
		return
	_art.show_edge(clampf((stays - since) / EDGE_FADE, 0.0, 1.0) if here else 0.0)
	_art.show_depth(0.0 if here else (-since / approach if since < 0.0 else (stays - since) / LEAVE))
	if not was_seen:
		_art.reset_physics_interpolation()


func last_tick() -> int:
	if every > 0.0:
		return RoomClock.FOREVER
	return maxi(super(), ceili((arrives + stays + LEAVE) * Engine.physics_ticks_per_second))


func counts_at(ticks: int) -> bool:
	return _counts(_since_arrival(ticks))


func _counts(since: float) -> bool:
	return since >= 0.0 and since <= stays


func _since_arrival(ticks: int) -> float:
	var since := RoomClock.seconds(ticks) - arrives
	return since if every <= 0.0 else fposmod(since + approach, every) - approach
