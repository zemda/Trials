class_name FishInMouth
extends Sprite2D
## flaps between his teeth until he comes to another flag or dies

const TEETH := Vector2(9.0, -15.0)
const FLAPS := 9.0
## px, a flag this near was there when he got it
const HERE := 160.0

var _age := 0.0
var _player: Player:
	get:
		return GameManager.get_player()


func _ready() -> void:
	add_to_group(LevelManager.DEBRIS)
	for flag: Checkpoint in get_tree().get_nodes_in_group(Checkpoint.GROUP):
		if flag.global_position.distance_to(_player.global_position) > HERE:
			flag.checkpoint_activated.connect(queue_free.unbind(1))
	_process(0.0)


func _process(delta: float) -> void:
	_age += delta
	frame = int(_age * FLAPS) % hframes
	flip_h = _player.animated_sprite_2d.flip_h
	global_position = _player.global_position + TEETH * Vector2(-1.0 if flip_h else 1.0, 1.0)
