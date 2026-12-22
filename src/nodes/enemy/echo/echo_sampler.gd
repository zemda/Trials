class_name EchoSampler
extends RefCounted

var player: Player

var _hook: Node2D


func _init(target: Player) -> void:
	player = target
	_hook = target.get_node_or_null("GrapplingHook")


func body_rect() -> Rect2:
	var collision := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision == null or collision.shape == null:
		return Rect2(player.global_position + Vector2(-7.0, -28.0), Vector2(14.0, 31.0))
	return collision.global_transform * collision.shape.get_rect()


func record(tape: EchoTape, tick: int) -> void:
	var shown := player.visible and not player.is_dead
	tape.record(tick, player.global_position, player.animated_sprite_2d.flip_h, shown, _line(), FigureState.of(player))


func _line() -> PackedVector2Array:
	if _hook != null and _hook.hooked:
		return _hook.get_rope_points()
	if player.is_attached_to_rope:
		for node in player.get_tree().get_nodes_in_group(Climbable.GROUP):
			var rope := node as Climbable
			if rope != null and rope.is_held():
				var line := PackedVector2Array([Climbable.hands_of(player)])
				var bends := rope.bend_points()
				for i in range(bends.size() - 1, -1, -1):
					line.append(bends[i])
				line.append(rope.global_position)
				return line
	return PackedVector2Array()
