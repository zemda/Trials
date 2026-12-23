extends Node
## the act begins with him where the last picture left him, then the view goes to its own place

const NEAR := 64.0

@export var view: RestingView
## where he was in it, from the left
@export var place := 0.84
@export var waits := 0.5
## how far left it may look until then
@export var left := -640

var _waited := 0.0
var _goes_to := 0.0


func _ready() -> void:
	add_to_group(LevelManager.RESETS)


func reset() -> void:
	if _waited > 0.0:
		_leave()


func _physics_process(delta: float) -> void:
	var level := LevelManager.of(self)
	var player := GameManager.get_player()
	var camera := player.camera
	if _waited == 0.0:
		if player.global_position.distance_to(level.player_start_point.global_position) > NEAR:
			queue_free()
			return
		_goes_to = view.place
		view.place = place
		camera.limit_left = left
	_waited += delta
	if _waited < waits:
		return
	view.place = _goes_to
	var edge := camera.get_screen_center_position().x - camera.get_viewport_rect().size.x * 0.5 / camera.zoom.x
	if edge >= level.camera_limit_left:
		camera.limit_left = int(level.camera_limit_left)
		_leave()


func _leave() -> void:
	view.place = _goes_to
	queue_free()
