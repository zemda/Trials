extends Area2D

@export_range(0.0, 100.0) var fade_duration: float = 0.4
@export_range(0.0, 1.0) var visible_alpha: float = 1.0
@export_range(0.0, 1.0) var hidden_alpha: float = 0.1

var _target: CanvasItem
var _tween: Tween


func _ready() -> void:
	_target = get_parent() as CanvasItem
	if _target:
		_target.modulate.a = visible_alpha


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		_fade_to(hidden_alpha)


func _on_body_exited(body: Node2D) -> void:
	if body is Player:
		_fade_to(visible_alpha)


func _fade_to(alpha: float) -> void:
	if _target == null:
		return
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_target, "modulate:a", alpha, fade_duration)
