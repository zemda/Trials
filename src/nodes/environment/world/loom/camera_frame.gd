class_name CameraFrame
extends Node2D
## While he is inside the view stands still on one picture, outside it follows him again. The next one takes over from it.

const TILE := 16.0
## px in one tick, more is a portal
const LEAP := 64.0

## in tiles, where he has to be
@export var size := Vector2i(52, 30)
## middle of the picture, from here
@export var middle := Vector2.ZERO
## in tiles, a picture larger than the view goes with him up to its edges
@export var picture := Vector2i.ZERO
@export var ease_time := 0.95
## px/s its edges draw back once he has left, the view never moves faster to him
@export var release_speed := 480.0

static var _holder: CameraFrame
## the limits of the level while ours lie over them, and ours
static var _free := Rect2i()
static var _laid := Rect2i()

var _share := 0.0
var _from := Vector2.ZERO
var _cut := true
var _held := false
var _last := Vector2.INF
var _player: Player


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	_player = GameManager.get_player()


# the limits stay where they are over the body, the level sets its own as he wakes
func reset() -> void:
	_held = false
	_share = 0.0
	_cut = true


func _physics_process(delta: float) -> void:
	# a level started on its own has him one tick later
	if not is_instance_valid(_player) or not _player.is_node_ready():
		return
	var inside := Rect2(Vector2(size) * TILE * -0.5, Vector2(size) * TILE).has_point(to_local(_player.global_position))
	var leapt := _player.global_position.distance_to(_last) > LEAP
	_last = _player.global_position
	if not inside:
		_cut = false
		if _held and leapt:
			_limit(_free)
			_held = false
			_share = 0.0
		elif _held:
			_let_go(delta)
		return
	if _share == 1.0:
		return
	var camera := _player.camera
	if not _held:
		if _limits() != _laid:
			_free = _limits()
		if is_instance_valid(_holder):
			_holder._held = false
		_holder = self
		_held = true
	if _share == 0.0:
		_from = camera.get_screen_center_position() - camera.offset
	_share = 1.0 if _cut else minf(_share + delta / ease_time, 1.0)
	var half := (camera.get_viewport_rect().size / camera.zoom).max(Vector2(picture) * TILE) * 0.5
	var at := _from.lerp(global_position + middle, smoothstep(0.0, 1.0, _share))
	var corner := Vector2i((at - half).floor())
	_limit(Rect2i(corner, Vector2i((at + half).ceil()) - corner))
	if _cut:
		camera.cut()
	_cut = false


func _let_go(delta: float) -> void:
	_share = 0.0
	var now := _limits()
	var step := roundi(release_speed * delta)
	var from := Vector2i(
			int(move_toward(now.position.x, _free.position.x, step)), int(move_toward(now.position.y, _free.position.y, step)))
	var to := Vector2i(int(move_toward(now.end.x, _free.end.x, step)), int(move_toward(now.end.y, _free.end.y, step)))
	_limit(Rect2i(from, to - from))
	_held = _limits() != _free


func _limits() -> Rect2i:
	var camera := _player.camera
	return Rect2i(camera.limit_left, camera.limit_top, camera.limit_right - camera.limit_left, camera.limit_bottom - camera.limit_top)


func _limit(to: Rect2i) -> void:
	_laid = to
	var camera := _player.camera
	camera.limit_left = to.position.x
	camera.limit_top = to.position.y
	camera.limit_right = to.end.x
	camera.limit_bottom = to.end.y
