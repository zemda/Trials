extends TrialsTest


func test_mount_ends_at_the_first_thing_above_or_at_its_own_anchor() -> void:
	var ceiling := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	(shape.shape as RectangleShape2D).size = Vector2(64, 16)
	ceiling.add_child(shape)
	ceiling.position = Vector2(0, -108)
	var scene: PackedScene = load("res://nodes/environment/world/chain/Chain.tscn")
	var hung := scene.instantiate() as Node2D
	var loose := scene.instantiate() as Node2D
	loose.position = Vector2(4000, 0)
	var overhang := (load("res://levels/level_tile_map.tscn") as PackedScene).instantiate() as TileMapLayer
	overhang.collision_enabled = false
	var source_id := overhang.tile_set.get_source_id(0)
	overhang.set_cell(Vector2i(125, -4), source_id, overhang.tile_set.get_source(source_id).get_tile_id(0))
	var under_overhang := scene.instantiate() as Node2D
	under_overhang.position = Vector2(2008, 0)
	var portal := Area2D.new()
	var portal_shape := CollisionShape2D.new()
	portal_shape.shape = RectangleShape2D.new()
	(portal_shape.shape as RectangleShape2D).size = Vector2(32, 32)
	portal.add_child(portal_shape)
	portal.add_to_group(&"teleport")
	portal.position = Vector2(3000, -80)
	var under_portal := scene.instantiate() as Node2D
	under_portal.position = Vector2(3000, 0)
	var nodes: Array[Node] = [ceiling, overhang, portal, hung, loose, under_overhang, under_portal]
	for node in nodes:
		get_tree().root.add_child(node)
	await physics_frames(3)
	var overhang_rod := under_overhang.get_node("Mount/Rod") as Sprite2D
	check(is_equal_approx(overhang_rod.region_rect.size.y, 48.0), "the rod ends under a block that is only drawn (%.1f)" % overhang_rod.region_rect.size.y)
	check((under_overhang.get_node("Mount/Bracket") as Sprite2D).visible, "a bracket holds it to the drawn block")
	var portal_rod := under_portal.get_node("Mount/Rod") as Sprite2D
	check(is_equal_approx(portal_rod.region_rect.size.y, 64.0), "the rod stops under a portal (%.1f)" % portal_rod.region_rect.size.y)
	check(not (under_portal.get_node("Mount/Bracket") as Sprite2D).visible, "nothing is bolted to a portal")
	var rod := hung.get_node("Mount/Rod") as Sprite2D
	check(is_equal_approx(rod.region_rect.size.y, 100.0), "the rod ends at the underside of the tile (%.1f)" % rod.region_rect.size.y)
	check((hung.get_node("Mount/Bracket") as Sprite2D).visible, "a bracket holds it to the tile")
	var mount := loose.get_node("Mount") as ChainMount
	check(is_equal_approx((mount.get_node("Rod") as Sprite2D).region_rect.size.y, mount.open_drop), "with nothing above the rod is a short drop")
	var anchor := mount.get_node("Anchor") as Sprite2D
	check(anchor.visible and not (mount.get_node("Bracket") as Sprite2D).visible, "in the open air an anchor piece holds the rod instead of a bracket")
	check(is_equal_approx(anchor.global_position.y + anchor.offset.y + anchor.texture.get_height(), loose.global_position.y - mount.open_drop), "the anchor sits on the top of the rod")
	check(not (hung.get_node("Mount/Anchor") as Sprite2D).visible and not (under_portal.get_node("Mount/Anchor") as Sprite2D).visible, "no anchor piece under a block or a portal")
	check(hung.find_children("*", "CollisionObject2D", true, false).all(func(body: Node) -> bool: return not mount.is_ancestor_of(body)) and mount.find_children("*", "CollisionObject2D", true, false).is_empty(), "the mount adds no bodies")
	for node in nodes:
		node.queue_free()
	await physics_frames(2)
