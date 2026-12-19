class_name MovementProfile
extends RefCounted

enum Shape { CIRCLE, BOX }

var run_speed: float = 160.0
var jump_speed: float = 375.0
var gravity: float = 980.0
var ticks_per_second: int = 60
var shape: Shape = Shape.CIRCLE
var body_size: Vector2 = Vector2(14.0, 14.0)
var body_offset: Vector2 = Vector2.ZERO
var floor_max_angle: float = deg_to_rad(45.0)
var floor_snap_length: float = 1.0
var safe_margin: float = 0.08


static func from_body(body: CharacterBody2D, speed: float, jump: float) -> MovementProfile:
	var profile := MovementProfile.new()
	profile.run_speed = speed
	profile.jump_speed = jump
	profile.ticks_per_second = Engine.physics_ticks_per_second
	profile.floor_max_angle = body.floor_max_angle
	profile.floor_snap_length = body.floor_snap_length
	profile.safe_margin = body.safe_margin

	var gravity_vector := Vector2.ZERO
	if body.is_inside_tree():
		gravity_vector = body.get_gravity()
	if gravity_vector == Vector2.ZERO:
		gravity_vector = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0) \
				* ProjectSettings.get_setting("physics/2d/default_gravity_vector", Vector2.DOWN)
	profile.gravity = gravity_vector.y

	for child in body.get_children():
		var collision := child as CollisionShape2D
		if collision == null or collision.shape == null or collision.disabled:
			continue
		var scale := collision.scale.abs()
		profile.body_offset = collision.position
		if collision.shape is CircleShape2D:
			var diameter: float = (collision.shape as CircleShape2D).radius * 2.0 * maxf(scale.x, scale.y)
			profile.shape = Shape.CIRCLE
			profile.body_size = Vector2(diameter, diameter)
		elif collision.shape is CapsuleShape2D:
			var capsule := collision.shape as CapsuleShape2D
			profile.shape = Shape.BOX
			profile.body_size = Vector2(capsule.radius * 2.0 * scale.x, capsule.height * scale.y)
		elif collision.shape is RectangleShape2D:
			profile.shape = Shape.BOX
			profile.body_size = (collision.shape as RectangleShape2D).size * scale
		else:
			var rect := collision.shape.get_rect()
			profile.shape = Shape.BOX
			profile.body_size = rect.size * scale
			profile.body_offset += rect.get_center() * scale
		break
	return profile


func radius() -> float:
	return body_size.x * 0.5


func origin_to_bottom() -> float:
	return body_offset.y + body_size.y * 0.5


func delta_time() -> float:
	return 1.0 / float(ticks_per_second)


func graph_key() -> String:
	var size := Vector2(_round_up_half(body_size.x), _round_up_half(body_size.y))
	return "%s|%.1f|%.1f|%.1f|%d|%.1fx%.1f|%.3f|%.2f|%.3f" % [
		Shape.keys()[shape], run_speed, jump_speed, gravity, ticks_per_second,
		size.x, size.y, floor_max_angle, floor_snap_length, safe_margin]


func graph_profile() -> MovementProfile:
	var copy := duplicate_profile()
	copy.body_size = Vector2(_round_up_half(body_size.x), _round_up_half(body_size.y))
	copy.body_offset = Vector2.ZERO
	return copy


func duplicate_profile() -> MovementProfile:
	var copy := MovementProfile.new()
	copy.run_speed = run_speed
	copy.jump_speed = jump_speed
	copy.gravity = gravity
	copy.ticks_per_second = ticks_per_second
	copy.shape = shape
	copy.body_size = body_size
	copy.body_offset = body_offset
	copy.floor_max_angle = floor_max_angle
	copy.floor_snap_length = floor_snap_length
	copy.safe_margin = safe_margin
	return copy


static func _round_up_half(value: float) -> float:
	# sizes up to 0.05 px past a half step keep that step and share its graph
	return ceilf(value * 2.0 - 0.1) * 0.5
