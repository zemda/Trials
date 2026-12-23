class_name MudOff
extends CPUParticles2D
## what has lain on a house pours off it when it gets up

@export var house: WalkingHouse
## px of the eaves under the ridge
@export var eaves := 36.0


func _ready() -> void:
	house.woke.connect(_pour)
	finished.connect(set_physics_process.bind(false))
	add_to_group(LevelManager.RESETS)
	reset()


func reset() -> void:
	emitting = false
	set_physics_process(false)


func _pour() -> void:
	set_physics_process(true)
	restart()


func _physics_process(_delta: float) -> void:
	position.y = house.deck_height() + eaves - house.global_position.y
