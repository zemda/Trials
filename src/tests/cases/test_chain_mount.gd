extends TrialsTest

const ROUTE_ANCHORS := {"Level14.tscn": [Vector2(7000.0, 928.0)]}
const MIN_GROUND_CELLS := 5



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
	var overhang_rod := under_overhang.get_node("Mount/Rod") as ChainRod
	check(is_equal_approx(overhang_rod.length, 48.0), "the rod ends under a block that is only drawn (%.1f)" % overhang_rod.length)
	check((under_overhang.get_node("Mount/Bracket") as Sprite2D).visible, "a bracket holds it to the drawn block")
	var portal_mount := under_portal.get_node("Mount") as ChainMount
	check(is_equal_approx((portal_mount.get_node("Rod") as ChainRod).length, portal_mount.holder_drop), "under a portal it hangs from its own holder")
	check(not (portal_mount.get_node("Bracket") as Sprite2D).visible, "nothing is bolted to a portal")
	var rod := hung.get_node("Mount/Rod") as ChainRod
	check(is_equal_approx(rod.length, 100.0), "the rod ends at the underside of the tile (%.1f)" % rod.length)
	check((hung.get_node("Mount/Bracket") as Sprite2D).visible, "a bracket holds it to the tile")
	var mount := loose.get_node("Mount") as ChainMount
	check(is_equal_approx((mount.get_node("Rod") as ChainRod).length, mount.holder_drop), "in the open air a short chain runs up to its own holder")
	check((mount.get_node("Holder") as Sprite2D).visible and not (mount.get_node("Bracket") as Sprite2D).visible, "the holder shows, no fitting")
	check(not (hung.get_node("Mount/Holder") as Sprite2D).visible, "no holder under a near ceiling")
	check(hung.find_children("*", "CollisionObject2D", true, false).all(func(body: Node) -> bool: return not mount.is_ancestor_of(body)) and mount.find_children("*", "CollisionObject2D", true, false).is_empty(), "the mount adds no bodies")
	for node in nodes:
		node.queue_free()
	await physics_frames(2)


func test_no_mount_in_any_level_sits_inside_solid_ground() -> void:
	for level in LevelCatalog.levels:
		var root := (load(level.path) as PackedScene).instantiate()
		get_tree().root.add_child(root)
		await physics_frames(4)
		var mounts := root.find_children("*", "ChainMount", true, false)
		var layers := root.find_children("*", "TileMapLayer", true, false)
		for mount: ChainMount in mounts:
			var rod := mount.get_node("Rod") as ChainRod
			var area := Rect2(mount.global_position + Vector2(-0.5, -rod.length + 1.0), Vector2(1.0, maxf(rod.length - 2.0, 0.0)))
			check(not _tile_in(layers, area), "%s: a mount at %s overlaps drawn ground" % [level.path.get_file(), mount.global_position])
		root.queue_free()
		await physics_frames(2)


func _tile_in(layers: Array[Node], area: Rect2) -> bool:
	for layer: TileMapLayer in layers:
		if layer.tile_set == null or not layer.is_visible_in_tree():
			continue
		var from := layer.local_to_map(layer.to_local(area.position))
		var to := layer.local_to_map(layer.to_local(area.end))
		for x in range(mini(from.x, to.x), maxi(from.x, to.x) + 1):
			for y in range(mini(from.y, to.y), maxi(from.y, to.y) + 1):
				if layer.get_cell_source_id(Vector2i(x, y)) != -1:
					return true
	return false


func test_every_bracket_in_every_level_is_bolted_to_real_ground() -> void:
	for level in LevelCatalog.levels:
		var root := (load(level.path) as PackedScene).instantiate()
		get_tree().root.add_child(root)
		await physics_frames(4)
		var layers := root.find_children("*", "TileMapLayer", true, false)
		for mount: ChainMount in root.find_children("*", "ChainMount", true, false):
			var bracket := mount.get_node("Bracket") as Sprite2D
			if not bracket.visible or mount.global_position in ROUTE_ANCHORS.get(level.path.get_file(), []):
				continue
			var rod := mount.get_node("Rod") as ChainRod
			var above := Rect2(mount.global_position + Vector2(-0.5, -rod.length - 2.0), Vector2(1.0, 2.0))
			check(_ground_in(layers, above), "%s: a bracket at %s has no ground above it" % [level.path.get_file(), mount.global_position])
		root.queue_free()
		await physics_frames(2)


func _ground_in(layers: Array[Node], area: Rect2) -> bool:
	for layer: TileMapLayer in layers:
		if layer.tile_set == null or not layer.is_visible_in_tree():
			continue
		var from := layer.local_to_map(layer.to_local(area.position))
		var to := layer.local_to_map(layer.to_local(area.end))
		for x in range(mini(from.x, to.x), maxi(from.x, to.x) + 1):
			for y in range(mini(from.y, to.y), maxi(from.y, to.y) + 1):
				if layer.get_cell_source_id(Vector2i(x, y)) != -1 and _mass_of(layer, Vector2i(x, y)) >= MIN_GROUND_CELLS:
					return true
	return false


func _mass_of(layer: TileMapLayer, start: Vector2i) -> int:
	var seen := {start: true}
	var open: Array[Vector2i] = [start]
	while not open.is_empty() and seen.size() < MIN_GROUND_CELLS:
		var cell: Vector2i = open.pop_back()
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := cell + side
			if not seen.has(next) and layer.get_cell_source_id(next) != -1:
				seen[next] = true
				open.append(next)

	return seen.size()
