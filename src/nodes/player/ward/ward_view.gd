class_name WardView
extends Sprite2D

const KIT_KEY: StringName = &"ward_ring"
const FLASH := Color(1.8, 2.0, 2.0)

var _tween: Tween


func _ready() -> void:
	texture = MapKit.texture_for(self, KIT_KEY, texture)
	visible = false


func show_ring(seconds: float) -> void:
	_kill()
	visible = true
	modulate = Color.WHITE
	scale = Vector2(0.5, 0.5)
	_tween = _tween_in_physics()
	_tween.tween_property(self, "scale", Vector2.ONE, seconds * 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate:a", 0.0, seconds * 0.6)


func hide_ring() -> void:
	_kill()
	visible = false


func flash() -> void:
	modulate = FLASH


func _tween_in_physics() -> Tween:
	var tween := create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	return tween


func _kill() -> void:
	if _tween != null:
		_tween.kill()
