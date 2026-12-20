class_name EchoSampler
extends RefCounted

var player: Player
var frames: SpriteFrames

var _hook: Node2D
var _sprite: AnimatedSprite2D


func _init(target: Player) -> void:
	player = target
	_hook = target.get_node_or_null("GrapplingHook")
	_sprite = target.get_node_or_null("AnimatedSprite2D")
	if _sprite != null:
		frames = _sprite.sprite_frames


func body_rect() -> Rect2:
	var collision := player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision == null or collision.shape == null:
		return Rect2(player.global_position + Vector2(-7.0, -28.0), Vector2(14.0, 31.0))
	return collision.global_transform * collision.shape.get_rect()


func record(tape: EchoTape, tick: int) -> void:
	var anim := _sprite.animation as String if _sprite != null else ""
	var frame := _sprite.frame if _sprite != null else 0
	var flip := _sprite.flip_h if _sprite != null else false
	var shown := player.visible and not player.is_dead
	tape.record(tick, player.global_position, anim, frame, flip, shown, _line(), RigStateCodec.pack_player(player))


func _line() -> PackedVector2Array:
	if _hook != null and _hook.hooked:
		return _hook.get_rope_points()
	if player.is_attached_to_rope:
		for node in player.get_tree().get_nodes_in_group(Rope.GROUP):
			var rope := node as Rope
			if rope != null and rope.is_held():
				var line := PackedVector2Array([Rope.hands_of(player)])
				var bends := rope.bend_points()
				for i in range(bends.size() - 1, -1, -1):
					line.append(bends[i])
				line.append(rope.global_position)
				return line
	return PackedVector2Array()
