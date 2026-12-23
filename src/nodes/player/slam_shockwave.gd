class_name SlamShockwave
extends RefCounted

const RECEIVERS := &"slam_receivers"
const FEET := Vector2(0.0, 3.0)
const HALF_WIDTH := 7.0
const WORLD_LAYER := 1
const ENEMY_LAYER := 8
const PLATE_REACH := Vector2(12.0, 6.0)
const ENEMY_HEIGHT := 40.0


static func strike(player: Player) -> void:
	var data := player.movement_data
	var feet := player.global_position + FEET
	var reach := data.slam_break_reach
	for body in _bodies(player, Rect2(feet.x - reach, feet.y - 10.0, reach * 2.0, 20.0), WORLD_LAYER):
		if body is CrackedBlock and body.breaks_from_slam:
			body.break_block()
	for node in player.get_tree().get_nodes_in_group(SwitchTarget.TRIGGERS):
		var offset: Vector2 = (node as Node2D).global_position - feet
		if node is SwitchPlate and absf(offset.x) <= PLATE_REACH.x and absf(offset.y) <= PLATE_REACH.y:
			node.heavy_press()
	for node in player.get_tree().get_nodes_in_group(RECEIVERS):
		node.slammed(feet)
	reach = data.slam_shockwave_reach
	for body in _bodies(player, Rect2(feet.x - reach, feet.y - ENEMY_HEIGHT, reach * 2.0, ENEMY_HEIGHT + 8.0), ENEMY_LAYER):
		if body.has_method("stagger"):
			var side := signf(body.global_position.x - feet.x)
			body.stagger(Vector2(side, -0.5) * data.slam_knockback)
	player.ability_visuals.shockwave(feet)


static func _bodies(player: Player, rect: Rect2, mask: int) -> Array[Object]:
	var box := RectangleShape2D.new()
	box.size = rect.size
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = box
	query.transform = Transform2D(0.0, rect.get_center())
	query.collision_mask = mask
	var found: Array[Object] = []
	for hit in player.get_world_2d().direct_space_state.intersect_shape(query, 32):
		found.append(hit.collider)
	return found
