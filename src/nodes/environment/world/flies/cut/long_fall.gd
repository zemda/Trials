class_name LongFall
extends Threshold
## A way out that is there only after the cut.

var _is_open := false


func _ready() -> void:
	super()
	add_to_group(LevelManager.RESETS)


func reset() -> void:
	_is_open = false


func open() -> void:
	_is_open = true


func _physics_process(delta: float) -> void:
	if _is_open:
		super(delta)
