@tool
class_name WoodBeyond
extends ThornRoof

var _wide := 0.0
var _passes := false


func _ready() -> void:
	super()
	if Engine.is_editor_hint():
		return
	_wide = box.x
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func reset() -> void:
	_passes = false
	fit(Vector2(_wide, box.y), 0.0)


func pass_by() -> void:
	_passes = true


func _physics_process(delta: float) -> void:
	if _passes and box.x > 0.0:
		fit(Vector2(maxf(box.x - land.speed * delta, 0.0), box.y), 0.0)
