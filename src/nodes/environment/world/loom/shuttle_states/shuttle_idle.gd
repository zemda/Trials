extends TrapState

@onready var shuttle: Shuttle = owner


func _enter() -> void:
	shuttle.get_node("Blade").hide()
	shuttle.set_physics_process(false)
	shuttle.queue_redraw()
