class_name HoverMark
extends ChalkMark
## Chalk in the air: wants him to rise into it on his wings.

## px under the chalk it already has him, he rises on while the stage knocks
@export var early := 22.0


func holds(player: Player) -> bool:
	var below := player.global_position.y + TakePuppet.FEET - global_position.y
	return absf(player.global_position.x - global_position.x) <= half_width and below >= -12.0 and below <= early


func is_content(player: Player) -> bool:
	return player.velocity.y < 0.0 and holds(player)
