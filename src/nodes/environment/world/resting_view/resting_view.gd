class_name RestingView
extends Node2D

# share of the picture and px that it goes in a second, to another place in it and higher
const PANS := 0.25
const RISES := 60.0

@export var between := Vector2.ZERO
## left edge of the picture it rests on, no change when nan
@export var left := 0.0
## how far up the picture may go in there, no change when nan
@export var top := NAN
## the same for the lower edge, which lifts the picture over him
@export var bottom := NAN
## once he is past x of this the left edge is its y, off when zero
@export var further := Vector2.ZERO
## once he stood past x of this the picture may go up to its y, off when zero
@export var higher := Vector2.ZERO
## up and down only from the ground
@export var calm := false
@export var ease_rate := 3.4
## px it lets the picture down, softly, once `look_down` was called and until he comes back to life
@export var looks_down := 0.0
@export_group("Leads")
## goes along with him instead of the rest
@export var leads_him := false
## the same with a house at speed, so his steps on it do not shake the picture
@export var leads: WalkingHouse
## where he is in the picture then, from the left
@export_range(0.1, 0.5, 0.01) var place := 0.25
## px over him that stay in the picture between these two, elsewhere it lies on its bottom limit
@export var headroom := 0.0
@export var rises_between := Vector2.ZERO
## x from, x to, and where he is in the picture there instead
@export var places: Array[Vector3] = []
## x from, x to, and px the picture lies higher there while he is not low down
@export var raises: Array[Vector3] = []

const LIFTS := 6.6
const LOOKS := 2.0

var _left := 0.0
var _top := 0.0
var _bottom := 0.0
var _free := Vector2i.ZERO
var _free_bottom := 0
var _wrote := Vector2i.ZERO
var _wrote_bottom := 0
var _has_left := false
var _has_top := false
var _has_bottom := false
var _holds := false
# where he last stood
var _stood := 0.0
# after a respawn it is there at once
var _back := true
var _place := 0.0
var _raised := 0.0
var _looks := false
var _looked := 0.0


func _ready() -> void:
	add_to_group(LevelManager.RESETS)


# the picture stays as it is while he dies in it
func reset() -> void:
	_back = true
	_looks = false
	_looked = 0.0


func look_down() -> void:
	_looks = true


func _physics_process(delta: float) -> void:
	var player := GameManager.get_player()
	if player == null or player.is_dead:
		return
	var camera := player.camera
	if not calm or _back or player.is_on_floor():
		_stood = player.global_position.x
	var inside := _stood > between.x and _stood < between.y
	var at_once := _back
	_back = false
	if _leads():
		var held := _holds
		_pan(player, INF if at_once else delta)
		_lead(player, inside)
		if at_once and (held or inside):
			camera.cut()
		return
	if inside and (at_once or _has_lost_one()):
		_take(camera)
	elif at_once:
		_free_camera(camera)
		return
	elif not inside:
		# the next view may have it by now
		_has_left = _has_left and camera.limit_left == _wrote.x
		_has_top = _has_top and camera.limit_top == _wrote.y
		_has_bottom = _has_bottom and camera.limit_bottom == _wrote_bottom
		if _has_left and _is_past_left(camera):
			camera.limit_left = _free.x
			_has_left = false
		if not (_has_left or _has_top or _has_bottom):
			return
	var rest := further.y if further != Vector2.ZERO and player.global_position.x > further.x else left
	var goal := Vector2(_free.x if is_nan(rest) else rest, _up_to()) if inside else Vector2(_wanted_left(camera), _free.y)
	var lower := bottom if inside and not is_nan(bottom) else float(_free_bottom)
	var nearer := 1.0 if at_once else 1.0 - exp(-ease_rate * delta)
	_left = lerpf(_left, goal.x, nearer)
	if calm and not at_once:
		nearer = 1.0 - exp(-LIFTS * delta)
	if _looks:
		_looked = lerpf(_looked, looks_down, 1.0 - exp(-LOOKS * delta))
	var dip := _looked if inside else 0.0
	_top = lerpf(_top, goal.y + dip, nearer)
	_bottom = lerpf(_bottom, lower + dip, nearer)
	_wrote = Vector2i(roundi(_left), roundi(_top))
	_wrote_bottom = roundi(_bottom)
	if _has_left:
		camera.limit_left = _wrote.x
	if _has_top:
		camera.limit_top = _wrote.y
	if _has_bottom:
		camera.limit_bottom = _wrote_bottom
	if not inside and (not _has_left or absf(_left - goal.x) < 1.0) and absf(_top - goal.y) < 1.0 and absf(_bottom - lower) < 1.0:
		_free_camera(camera)


func _has_lost_one() -> bool:
	return not (_has_left or is_nan(left)) or not (_has_top or _leaves_top()) or not (_has_bottom or is_nan(bottom))


func _take(camera: Camera2D) -> void:
	_free = Vector2i(camera.limit_left, camera.limit_top)
	_free_bottom = camera.limit_bottom
	var level := get_tree().current_scene as LevelManager
	if level != null:
		_free = Vector2i(int(level.camera_limit_left), int(level.camera_limit_top))
		_free_bottom = int(level.camera_limit_bottom)
	_left = camera.get_screen_center_position().x - _half_width(camera)
	_top = camera.limit_top
	_bottom = camera.limit_bottom
	_has_left = not is_nan(left)
	_has_top = not _leaves_top()
	_has_bottom = not is_nan(bottom)


func _half_width(camera: Camera2D) -> float:
	return camera.get_viewport_rect().size.x * 0.5 / camera.zoom.x


# the view went on alone, without the lead the edge no longer holds it
func _is_past_left(camera: Camera2D) -> bool:
	return camera.get_screen_center_position().x - camera.offset.x - _half_width(camera) > _left + 1.0


# the level's own edge is far off, easing there the view would snap back to him
func _wanted_left(camera: Camera2D) -> float:
	return maxf(camera.get_target_position().x - _half_width(camera), _free.x)


func _leaves_top() -> bool:
	return is_nan(top) and higher == Vector2.ZERO


func _up_to() -> float:
	if higher != Vector2.ZERO and _stood > higher.x:
		return higher.y
	return _free.y if is_nan(top) else top


func _free_camera(camera: Camera2D) -> void:
	if _has_left and camera.limit_left == _wrote.x:
		camera.limit_left = _free.x
	if _has_top and camera.limit_top == _wrote.y:
		camera.limit_top = _free.y
	if _has_bottom and camera.limit_bottom == _wrote_bottom:
		camera.limit_bottom = _free_bottom
	_has_left = false
	_has_top = false
	_has_bottom = false


func _leads() -> bool:
	return leads_him or leads != null


func _pan(player: Player, delta: float) -> void:
	var x := player.global_position.x
	var low := player.global_position.y > _lies(player.camera)
	_place = move_toward(_place, _there(places, x, place), PANS * delta)
	_raised = move_toward(_raised, 0.0 if low else _there(raises, x, 0.0), RISES * delta)


func _there(stretches: Array[Vector3], x: float, elsewhere: float) -> float:
	for stretch in stretches:
		if x > stretch.x and x < stretch.y:
			return stretch.z
	return elsewhere


func _lies(camera: Camera2D) -> float:
	return camera.limit_bottom - camera.get_viewport_rect().size.y * 0.5 / camera.zoom.y


func _lead(player: Player, inside: bool) -> void:
	var camera := player.camera
	if inside:
		var x := player.global_position.x if leads == null else leads.at.x
		var wide := camera.get_viewport_rect().size.x / camera.zoom.x
		camera.rest_on(Vector2(x + wide * (0.5 - _place), _height(player)))
	elif _holds:
		camera.follow()
	_holds = inside


func _height(player: Player) -> float:
	var camera := player.camera
	if headroom <= 0.0:
		return camera.get_screen_center_position().y
	var half := camera.get_viewport_rect().size.y * 0.5 / camera.zoom.y
	var lies := _lies(camera) - _raised
	var at := player.global_position
	if at.x < rises_between.x or at.x > rises_between.y:
		return lies
	return clampf(at.y - headroom + half, minf(camera.limit_top + half, lies), lies)
