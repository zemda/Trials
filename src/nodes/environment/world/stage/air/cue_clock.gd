class_name CueClock
extends RoomClock
## time that runs by itself once he has got where the scene wanted him, nothing on it shows before

@export var stage: TakeStage


func _ready() -> void:
	super()
	visible = false
	process_physics_priority = -20
	moved.connect(func(now: int) -> void: visible = now > 0)
	stage.began.connect(reset)


func _physics_process(_delta: float) -> void:
	if stage.is_played:
		ticks += 1


func _on_passed(_by: int) -> void:
	pass
