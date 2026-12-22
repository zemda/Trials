class_name RestingView
extends Node2D

@export var between := Vector2.ZERO
## left edge of the picture it rests on
@export var left := 0.0
## how far up the picture may go in there, no change when nan
@export var top := NAN
@export var ease_rate := 3.4
@export_group("Leads")
## goes along with him instead of the rest
@export var leads_him := false
## the same with a house at speed, so his steps on it do not shake the picture
@export var leads: WalkingHouse
## where he is in the picture then, from the left
@export_range(0.1, 0.5, 0.01) var place := 0.25

var _left := 0.0
var _top := 0.0
var _free := Vector2i.ZERO
var _wrote := Vector2i.ZERO
var _has_left := false
var _has_top := false
var _holds := false


func _ready() -> void:
	add_to_group(LevelManager.RESETS)


func reset() -> void:
	if _leads() and _holds:
		GameManager.get_player().camera.follow()
	_holds = false
	_has_left = false
	_has_top = false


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
		var level := get_tree().current_scene as LevelManager
		_free = Vector2i(camera.limit_left, camera.limit_top)
		if level != null:
			_free = Vector2i(int(level.camera_limit_left), int(level.camera_limit_top))
		_left = camera.get_screen_center_position().x - camera.get_viewport_rect().size.x * 0.5 / camera.zoom.x
		_top = camera.limit_top
		_has_left = true
		_has_top = not is_nan(top)
	elif not inside:
		# the next view may have it by now
		_has_left = _has_left and camera.limit_left == _wrote.x
		_has_top = _has_top and camera.limit_top == _wrote.y
		if not (_has_left or _has_top):
			return
	var goal := Vector2(left, _free.y if is_nan(top) else top) if inside else Vector2(_free)
	var nearer := 1.0 - exp(-ease_rate * delta)
	_left = lerpf(_left, goal.x, nearer)
	_top = lerpf(_top, goal.y, nearer)
	var is_back := not inside and absf(_left - goal.x) < 1.0 and absf(_top - goal.y) < 1.0
	_wrote = _free if is_back else Vector2i(roundi(_left), roundi(_top))
	if _has_left:
		camera.limit_left = _wrote.x
	if _has_top:
		camera.limit_top = _wrote.y
	if is_back:
		_has_left = false
		_has_top = false


func _leads() -> bool:
	return leads_him or leads != null


func _lead(player: Player, inside: bool) -> void:
	var camera := player.camera
	if inside:
		var x := player.global_position.x if leads == null else leads.at.x
		var wide := camera.get_viewport_rect().size.x / camera.zoom.x
		camera.rest_on(Vector2(x + wide * (0.5 - place), camera.get_screen_center_position().y))
	elif _holds:
		camera.follow()
	_holds = inside
