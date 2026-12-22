extends Area2D

@export_range(0.0, 100.0) var fade_duration: float = 0.4
@export_range(0.0, 1.0) var visible_alpha: float = 1.0
@export_range(0.0, 1.0) var hidden_alpha: float = 0.1

var _target: CanvasItem
var _tween: Tween
var _player_inside := false
var _guide_inside := false
var _opened := false
var _guide_figure: Node2D

@onready var _shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	# the guide plays with the tree paused
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	add_to_group(GuidePlayback.WATCHERS)
	_target = get_parent() as CanvasItem
	if _target:
		_target.modulate.a = visible_alpha


func _process(_delta: float) -> void:
	_guide_inside = _shape.shape.get_rect().has_point(_shape.to_local(_guide_figure.global_position))
	_update()


func follow_guide(figure: Node2D) -> void:
	_guide_figure = figure
	figure.tree_exiting.connect(_leave_guide)
	set_process(true)


func _leave_guide() -> void:
	set_process(false)
	# a checkpoint reads every object variable, a freed one is an error
	_guide_figure = null
	_guide_inside = false
	_update()


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		_player_inside = true
		_update()


func _on_body_exited(body: Node2D) -> void:
	if body is Player:
		_player_inside = false
		_update()


func _update() -> void:
	var open := _player_inside or _guide_inside
	if open != _opened:
		_opened = open
		_fade_to(hidden_alpha if open else visible_alpha)


func _fade_to(alpha: float) -> void:
	if _target == null:
		return
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_target, "modulate:a", alpha, fade_duration)
