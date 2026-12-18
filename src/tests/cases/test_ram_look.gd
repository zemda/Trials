extends RamTest

const DEMO := "res://tests/fixtures/ram_demo.tscn"
const FLAT := [
	"#..................................................#",
	"#..................................................#",
	"#..................................................#",
	"#..................................................#",
	"#..................................................#",
	"#..................................................#",
	"#..........R.....................S.................#",
	"####################################################",
]
const DRAWN := ["Body/Torso", "Body/Tail", "Body/Neck/Head", "Body/Neck/Head/Horn", "Body/Neck/Head/Blinker", "Body/Neck/Head/Eye"]


func test_body_and_back_are_where_they_always_were() -> void:
	var ram: Ram = load(RAM).instantiate()
	var body := ram.get_node("CollisionShape2D") as CollisionShape2D
	var body_box := body.shape as RectangleShape2D
	var back := ram.get_node("Back") as AnimatableBody2D
	var back_shape := back.get_node("CollisionShape2D") as CollisionShape2D
	var back_box := back_shape.shape as RectangleShape2D
	check(ram.collision_layer == 8 and ram.collision_mask == 1, "ram layer %d mask %d" % [ram.collision_layer, ram.collision_mask])
	check(body.position == Vector2(0, -20), "body shape at %s" % body.position)
	check(body_box.size == Vector2(34, 40), "body shape %s" % body_box.size)
	check(back.position == Vector2(0, -40), "back at %s" % back.position)
	check(back.collision_layer == 1024 and back.collision_mask == 0, "back layer %d mask %d" % [back.collision_layer, back.collision_mask])
	check(back_shape.position == Vector2(0, 3), "back shape at %s" % back_shape.position)
	check(back_box.size == Vector2(34, 6), "back shape %s" % back_box.size)
	check(back_shape.one_way_collision, "the back is one-way")
	check(Ram.BACK_HEIGHT == 40.0 and Ram.HALF_WIDTH == 17.0, "back %.0f px up, %.0f px half wide" % [Ram.BACK_HEIGHT, Ram.HALF_WIDTH])
	check(Ram.HEAD_REACH == 9.0 and Ram.HEAD_DEPTH == 14.0, "head reach %.0f depth %.0f" % [Ram.HEAD_REACH, Ram.HEAD_DEPTH])
	ram.free()


func test_the_drawn_back_is_flat_on_the_platform() -> void:
	var ram: Ram = load(RAM).instantiate()
	var rig := ram.get_node("Rig")
	var torso_top := {}
	for x in range(-17, 17):
		torso_top[x] = INF
	var poking := []
	for path: String in DRAWN:
		var sprite := rig.get_node(path) as Sprite2D
		var textures: Array[Texture2D] = [sprite.texture]
		if path.ends_with("Horn"):
			textures.append(RamRig.HORN_LETHAL)
		for texture in textures:
			for pixel in _drawn_pixels(sprite, texture, ram):
				if pixel.x < -17 or pixel.x >= 17:
					continue
				if pixel.y < -40:
					poking.append("%s %s" % [path.get_file(), pixel])
				if path == "Body/Torso":
					torso_top[int(pixel.x)] = minf(torso_top[int(pixel.x)], pixel.y)
	check(poking.is_empty(), "nothing drawn rises above the back over its width: %s" % [poking.slice(0, 6)])
	var uneven := []
	for x: int in torso_top:
		if torso_top[x] != -40.0:
			uneven.append("%d:%s" % [x, torso_top[x]])
	check(uneven.is_empty(), "the torso's top edge is the platform at every column: %s" % [uneven.slice(0, 6)])
	ram.free()


func test_only_a_ram_blind_behind_wears_blinkers_and_they_turn_with_its_head() -> void:
	await host_level()
	var made := arena(FLAT)
	var blind := spawn(made, made.cell("R"), {"sees_behind": false, "patrol_distance": 40.0, "start_facing": 1})
	var sighted := spawn(made, made.cell("S"), {"start_facing": -1})
	await physics_frames(3)
	check(blind.rig.blinker.is_visible_in_tree(), "the blind ram wears blinkers")
	check(not sighted.rig.blinker.is_visible_in_tree(), "the sighted ram does not")
	check(_blinker_side(blind) == 1, "facing right, its blinkers are on its right")
	var turned := await wait_for(func() -> bool: return blind.facing == -1, 4.0)
	check(turned >= 0, "it turns at the end of its patrol")
	await physics_frames(2)
	check(blind.rig.blinker.is_visible_in_tree(), "it still wears them after the turn")
	check(_blinker_side(blind) == -1 and blind.rig.scale.x == -1.0, "and they moved to its new front (side %d, rig %.0f)" % [_blinker_side(blind), blind.rig.scale.x])
	blind.patrol_distance = 0.0
	blind.fsm.change_state(blind.fsm.get_node("state_windup"))
	await physics_frames(ticks_for(blind.windup_time) - 2)
	check(blind.rig.blinker.texture == RamRig.BLINKERS[1] and blind.rig.head.texture == RamRig.HEADS[1], "with its head down it wears the lowered blinkers")
	check(blind.rig.blinker.is_visible_in_tree(), "and they stay shown")
	blind.fsm.change_state(blind.fsm.get_node("state_stun"))
	await physics_frames(20)
	check(blind.rig.blinker.is_visible_in_tree(), "dazed, it keeps them on")
	blind.sees_behind = true
	check(not blind.rig.blinker.visible, "they come off when it can see behind")
	blind.sees_behind = false
	check(blind.rig.blinker.visible, "and go back on when it cannot")
	await finish(made)


func test_blinkers_come_back_with_a_respawn() -> void:
	await load_level(DEMO)
	await physics_frames(30)
	var before := _demo_rams()
	check(before.size() == 4, "four rams in the demo (got %d)" % before.size())
	if before.size() != 4:
		return
	check(_worn(before) == [false, true, true, false], "rams B and C wear blinkers, A and D do not (%s)" % [_worn(before)])
	player().die()
	await physics_frames(90)
	var after := _demo_rams()
	check(after.size() == 4 and after[1] != before[1], "the rams were made again")
	if after.size() != 4:
		return
	check(_worn(after) == [false, true, true, false], "and the same two wear blinkers (%s)" % [_worn(after)])


func _drawn_pixels(sprite: Sprite2D, texture: Texture2D, ram: Node) -> Array[Vector2]:
	var image := texture.get_image()
	if image == null:
		image = Image.new()
		image.load_svg_from_string(FileAccess.get_file_as_string(texture.resource_path), 1.0)
	if image.is_compressed():
		image.decompress()
	var to_ram := Transform2D.IDENTITY
	var node: Node = sprite
	while node != ram:
		to_ram = (node as Node2D).transform * to_ram
		node = node.get_parent()
	var pixels: Array[Vector2] = []
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.5:
				var at := to_ram * (sprite.offset + Vector2(x + 0.5, y + 0.5))
				pixels.append(Vector2(floorf(at.x), floorf(at.y)))
	return pixels


func _blinker_side(ram: Ram) -> int:
	return int(signf(ram.rig.blinker.global_position.x - ram.global_position.x))


func _demo_rams() -> Array[Ram]:
	var found: Array[Ram] = []
	for node in get_tree().get_nodes_in_group(Ram.GROUP):
		if not node.is_queued_for_deletion():
			found.append(node)
	found.sort_custom(func(a: Ram, b: Ram) -> bool: return a.home.x < b.home.x)
	return found


func _worn(rams: Array[Ram]) -> Array[bool]:
	var worn: Array[bool] = []
	for ram in rams:
		worn.append(ram.rig.blinker.is_visible_in_tree())
	return worn
