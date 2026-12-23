class_name RestingView
extends Node2D

@export var between := Vector2.ZERO
## left edge of the picture it rests on
@export var left := 0.0
## how far up the picture may go in there, no change when nan
@export var top := NAN
## the same for the lower edge, which lifts the picture over him
@export var bottom := NAN
## once he is past x of this the left edge is its y, off when zero
@export var further := Vector2.ZERO
@export var ease_rate := 3.4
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


func _ready() -> void:
	add_to_group(LevelManager.RESETS)


func reset() -> void:
	var camera := GameManager.get_player().camera
	if _leads() and _holds:
		camera.follow()
	_free_camera(camera)
	_holds = false


func _physics_process(delta: float) -> void:
	var player := GameManager.get_player()
	if player == null or player.is_dead:
		return
	var camera := player.camera
	var inside := player.global_position.x > between.x and player.global_position.x < between.y
	if _leads():
		_lead(player, inside)
		return
	if inside and not _has_left:
		_take(camera)
	elif not inside:
		# the next view may have it by now
		_has_left = _has_left and camera.limit_left == _wrote.x
		_has_top = _has_top and camera.limit_top == _wrote.y
		_has_bottom = _has_bottom and camera.limit_bottom == _wrote_bottom
		if not (_has_left or _has_top or _has_bottom):
			return
	var rest := further.y if further != Vector2.ZERO and player.global_position.x > further.x else left
	var goal := Vector2(rest, _free.y if is_nan(top) else top) if inside else Vector2(_free)
	var lower := bottom if inside and not is_nan(bottom) else float(_free_bottom)
	var nearer := 1.0 - exp(-ease_rate * delta)
	_left = lerpf(_left, goal.x, nearer)
	_top = lerpf(_top, goal.y, nearer)
	_bottom = lerpf(_bottom, lower, nearer)
	_wrote = Vector2i(roundi(_left), roundi(_top))
	_wrote_bottom = roundi(_bottom)
	if _has_left:
		camera.limit_left = _wrote.x
	if _has_top:
		camera.limit_top = _wrote.y
	if _has_bottom:
		camera.limit_bottom = _wrote_bottom
	if not inside and absf(_left - goal.x) < 1.0 and absf(_top - goal.y) < 1.0 and absf(_bottom - lower) < 1.0:
		_free_camera(camera)


func _take(camera: Camera2D) -> void:
	_free = Vector2i(camera.limit_left, camera.limit_top)
	_free_bottom = camera.limit_bottom
	var level := get_tree().current_scene as LevelManager
	if level != null:
		_free = Vector2i(int(level.camera_limit_left), int(level.camera_limit_top))
		_free_bottom = int(level.camera_limit_bottom)
	_left = camera.get_screen_center_position().x - camera.get_viewport_rect().size.x * 0.5 / camera.zoom.x
	_top = camera.limit_top
	_bottom = camera.limit_bottom
	_has_left = true
	_has_top = not is_nan(top)
	_has_bottom = not is_nan(bottom)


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


func _lead(player: Player, inside: bool) -> void:
	var camera := player.camera
	if inside:
		var x := player.global_position.x if leads == null else leads.at.x
		var wide := camera.get_viewport_rect().size.x / camera.zoom.x
		camera.rest_on(Vector2(x + wide * (0.5 - place), _height(player)))
	elif _holds:
		camera.follow()
	_holds = inside


func _height(player: Player) -> float:
	var camera := player.camera
	if headroom <= 0.0:
		return camera.get_screen_center_position().y
	var half := camera.get_viewport_rect().size.y * 0.5 / camera.zoom.y
	var lies := camera.limit_bottom - half
	var at := player.global_position
	if at.x < rises_between.x or at.x > rises_between.y:
		return lies
	return clampf(at.y - headroom + half, minf(camera.limit_top + half, lies), lies)
