@tool
class_name Thicket
extends Sweep

@export var land: SlidingLand

var _wide := 0.0
var _passes := false


func _ready() -> void:
	super()
	if seen != null:
		(seen as ThornRoof).land = land
	if Engine.is_editor_hint():
		return
	_wide = size.x
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func reset() -> void:
	_passes = false
	size.x = _wide


func pass_by() -> void:
	_passes = true


func _physics_process(delta: float) -> void:
	if size.x <= 0.0:
		return
	if _passes:
		size.x = maxf(size.x - land.speed * delta, 0.0)
	super(delta)
