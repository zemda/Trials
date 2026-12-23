class_name RoomClock
extends Node2D
## starts over with every death, what obeys it connects to moved and poses from ticks alone

signal moved(ticks: int)

const GROUP := &"room_clocks"
const TILE := 16.0
const FOREVER := 1 << 30

## in tiles
@export var size := Vector2i(30, 18)
## X works in here
@export var gives_back := false

var ticks := 0:
	set(value):
		var now := clampi(value, 0, _end)
		if now != ticks:
			ticks = now
			moved.emit(now)

var pieces: Array[WreckPiece] = []

var _area: Rect2
var _player: Player:
	get:
		return GameManager.get_player()
var _spent := 0
var _end := 0
var _sweep := PhysicsTestMotionParameters2D.new()


static func around(node: Node2D, group := GROUP) -> RoomClock:
	for clock: RoomClock in node.get_tree().get_nodes_in_group(group):
		if clock.area().has_point(node.global_position):
			return clock
	return null


static func seconds(time: int) -> float:
	return time / float(Engine.physics_ticks_per_second)


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	_area = area()
	WorldLaw.of(self).passed.connect(_on_passed)


func area() -> Rect2:
	var extent := Vector2(size) * TILE
	return Rect2(global_position - extent / 2.0, extent)


func join(piece: WreckPiece) -> void:
	if (piece as Node) is CollisionObject2D:
		pieces.append(piece)
		_sweep.exclude_bodies += [(piece as Node as CollisionObject2D).get_rid()]
	run_until(piece.last_tick())
	moved.connect(piece.follow)
	piece.follow(ticks)


func run_until(tick: int) -> void:
	_end = maxi(_end, tick)


func reset() -> void:
	_spent = 0
	ticks = 0


func after_jump(air: int) -> int:
	return ticks + air


func owed() -> int:
	return _spent if gives_back else 0


func claim(most: int) -> int:
	var given := mini(owed(), most)
	_spent = 0
	return given


func free_ticks_back(most: int) -> int:
	var farthest := mini(most, ticks)
	var ridden := _ridden()
	for back in range(1, farthest + 1):
		if not _is_free_at(ticks - back, ridden):
			return back - 1
	return farthest


func _on_passed(by: int) -> void:
	if _player.is_carried or not _area.has_point(_player.global_position):
		return
	var ridden := _ridden()
	var at := ridden.position if ridden != null else Vector2.ZERO
	var now := clampi(ticks + by, 0, _end)
	_spent += maxi(now - ticks, 0)
	ticks = now
	if ridden != null:
		_player.global_position += ridden.position - at


func _ridden() -> WreckPiece:
	if not _player.is_on_floor():
		return null
	for piece in pieces:
		if piece.carries(_player.body_rect()):
			return piece
	return null


func _is_free_at(then: int, ridden: WreckPiece) -> bool:
	var body := _player.body_rect()
	if ridden != null:
		var ride := ridden.position_at(then) - ridden.position
		if not ridden.counts_at(then) or _meets_wall(Vector2(ride.x, minf(ride.y, 0.0))):
			return false
		body.position += ride
	return pieces.all(func(piece: WreckPiece) -> bool: return piece == ridden or piece.is_clear_of(body, then))


func _meets_wall(motion: Vector2) -> bool:
	_sweep.from = _player.global_transform
	_sweep.motion = motion
	return PhysicsServer2D.body_test_motion(_player.get_rid(), _sweep)
