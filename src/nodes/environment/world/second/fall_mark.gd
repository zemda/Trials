class_name FallMark
extends Node2D
## a dashed man on the wall that will be the floor, there the player stands when the house has tipped

const DASH := 3.0
## how far out of the house he is shown, in px
const OUTSIDE := 48.0

## when it tips back instead
@export var back := false
@export var path_color := Color(1.0, 1.0, 1.0, 0.4)

var _player: Player:
	get:
		return GameManager.get_player()
var _clock: JumpClock
var _rise := 0.0
var _query := PhysicsShapeQueryParameters2D.new()
var _seen := Vector2.INF
## where the turn takes him
var _from := Vector2.ZERO

@onready var _house := owner as ThrownHouse


func _ready() -> void:
	_clock = RoomClock.around(self) as JumpClock
	if not back:
		_rise = _player.movement_data.jump_height_after(_clock.wait)
	var body := _player.body_rect().size
	var lying := RectangleShape2D.new()
	lying.size = Vector2(body.y, body.x) - Vector2.ONE
	_query.shape = lying
	_query.collision_mask = _player.collision_mask
	settle()
	watch(false)


## only while somebody is near
func watch(on: bool) -> void:
	hide()
	set_physics_process(on)


## the house has come to rest
func settle() -> void:
	_seen = Vector2.INF
	var through: Array[RID] = [_player.get_rid()]
	# doors that stand now lie in the floor then
	for door: Flap in get_parent().find_children("*", "Flap", false):
		if not door.lies():
			through.append(door.get_rid())
	_query.exclude = through


func _physics_process(_delta: float) -> void:
	if not _player.is_on_floor():
		return
	var body := _player.body_rect()
	visible = _clock.holds(body) and (not back or _clock.owed() > 0)
	if visible and body.position != _seen:
		_seen = body.position
		_from = _house.free_spot(body.get_center() + Vector2.UP * _rise)
		_lay(Vector2.LEFT if back else Vector2.RIGHT)


func _lay(side: Vector2) -> void:
	_query.transform = Transform2D(0.0, _from)
	_query.motion = side * (side.dot(_clock.global_position - _from) + _clock.inner.x * RoomClock.TILE / 2.0 + OUTSIDE)
	global_position = _from + _query.motion * get_world_2d().direct_space_state.cast_motion(_query)[0]
	global_rotation = -side.angle_to(Vector2.DOWN)
	queue_redraw()


func _draw() -> void:
	var turn := to_local(_from)
	if not back:
		draw_dashed_line(to_local(_seen + _player.body_rect().size / 2.0), turn, path_color, 1.0, DASH, true)
	draw_dashed_line(turn, Vector2.ZERO, path_color, 1.0, DASH, true)
