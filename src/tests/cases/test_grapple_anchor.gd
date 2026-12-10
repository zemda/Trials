extends TrialsTest
## The flying grapple anchor must stop at the first thing in its way, however
## long one frame is.

const ANCHOR_SCENE := preload("res://nodes/grappling_hook/anchor/GrappleAnchor.tscn")
# Far above every level, where nothing else is in the way.
const ORIGIN := Vector2(0.0, -6000.0)
const WALL_DISTANCE := 60.0
const WALL_THICKNESS := 4.0


func _thin_wall(level: Node, hookable: bool) -> StaticBody2D:
	var wall := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(WALL_THICKNESS, 200.0)
	shape.shape = rectangle
	wall.add_child(shape)
	if hookable:
		wall.add_to_group("Hookable")
	level.add_child(wall)
	wall.global_position = ORIGIN + Vector2(WALL_DISTANCE + WALL_THICKNESS * 0.5, 0.0)
	return wall


func _shoot_one_long_frame(level: Node) -> Area2D:
	var anchor: Area2D = ANCHOR_SCENE.instantiate()
	level.add_child(anchor)
	anchor.shoot(ORIGIN, ORIGIN + Vector2(300.0, 0.0))
	# A tenth of a second in one step: 80 px, far past the wall and the old 15 px ray.
	anchor._process(0.1)
	return anchor


func test_anchor_does_not_fly_through_a_thin_wall_on_a_long_frame() -> void:
	var level: Node = await load_level("res://levels/level01/Level01.tscn")
	var wall := _thin_wall(level, false)
	await physics_frames(3)

	var anchor := _shoot_one_long_frame(level)
	check_near(anchor.global_position.x, ORIGIN.x + WALL_DISTANCE, 1.0, "the anchor stopped at the wall")
	check(anchor._is_fading, "a wall that cannot be hooked ends the shot")
	await physics_frames(20)
	wall.queue_free()


func test_anchor_hooks_a_thin_hookable_surface_on_a_long_frame() -> void:
	var level: Node = await load_level("res://levels/level01/Level01.tscn")
	var wall := _thin_wall(level, true)
	await physics_frames(3)

	var hits: Array[Vector2] = []
	var anchor: Area2D = ANCHOR_SCENE.instantiate()
	level.add_child(anchor)
	anchor.hit_hookable.connect(func(hit_position: Vector2, _collider: Object) -> void: hits.append(hit_position))
	anchor.shoot(ORIGIN, ORIGIN + Vector2(300.0, 0.0))
	anchor._process(0.1)

	check(hits.size() == 1, "the surface was hooked (hits: %d)" % hits.size())
	if hits.size() == 1:
		check_near(hits[0].x, ORIGIN.x + WALL_DISTANCE, 1.0, "hooked at the near face")
	anchor.queue_free()
	wall.queue_free()
