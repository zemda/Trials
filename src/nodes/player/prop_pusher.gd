class_name PropPusher
extends ShapeCast2D

var _player: Player


func _ready() -> void:
	_player = get_parent() as Player


func push() -> void:
	force_shapecast_update()
	if not is_colliding():
		return
	for i in get_collision_count():
		var body := get_collider(i) as RigidBody2D
		if body == null:
			continue
		var contact := get_collision_point(i)
		if body.is_in_group("Plank"):
			_push_plank(body, contact)
		if body.is_in_group("Chain"):
			_push_link(body, contact)


func _push_link(link: RigidBody2D, contact: Vector2) -> void:
	var speed := _player.velocity.length()
	var share := lerpf(0.0, 1.0, speed / 80.0) if speed < 80.0 else lerpf(1.0, 2.0, (speed - 80.0) / 120.0)
	var force := _player.velocity.normalized() * -500.0 * share
	# godot 3 argument order, the levels were tuned with it
	link.apply_impulse(contact - _player.global_position, force)


func _push_plank(plank: RigidBody2D, contact: Vector2) -> void:
	if _player.global_position.y > plank.global_position.y:
		return
	plank.apply_impulse(Vector2(0, 0.8), contact - plank.global_position)
