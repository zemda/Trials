class_name SkullSmoke
extends CPUParticles2D
## smoulders on his skull until he takes a flag or dies

const SKULL := Vector2(0.0, -26.0)

var _player: Player:
	get:
		return GameManager.get_player()


func _ready() -> void:
	add_to_group(LevelManager.DEBRIS)
	for flag: Checkpoint in get_tree().get_nodes_in_group(Checkpoint.GROUP):
		flag.checkpoint_activated.connect(queue_free.unbind(1))
	_physics_process(0.0)


func _physics_process(_delta: float) -> void:
	global_position = _player.global_position + SKULL
