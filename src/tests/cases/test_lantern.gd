extends TrialsTest

const ROOM := "res://levels/lantern_room/LanternRoom.tscn"

var _first: Lantern
var _second: Lantern


func _stage() -> Array[PhaseBlock]:
	await load_level(ROOM)
	var lanterns: Array[Lantern] = []
	for node in get_tree().get_nodes_in_group("light_source"):
		lanterns.append(node)
	lanterns.sort_custom(func(a: Lantern, b: Lantern) -> bool: return a.global_position.x < b.global_position.x)
	_first = lanterns[0]
	_second = lanterns[1]
	for lantern in lanterns:
		lantern.extinguish()
	await physics_frames(3)
	var blocks: Array[PhaseBlock] = []
	for node in get_tree().get_nodes_in_group("phase_blocks"):
		blocks.append(node)
	return blocks


func _solid_count() -> int:
	return get_tree().get_nodes_in_group("phase_blocks").filter(func(b: PhaseBlock) -> bool: return b.is_solid()).size()


func _walk_onto(lantern: Lantern) -> void:
	player().global_position = lantern.global_position + Vector2(-40.0, -8.0)
	player().velocity = Vector2.ZERO
	await physics_frames(3)
	player().global_position = lantern.global_position + Vector2(0.0, -8.0)
	await physics_frames(3)


func test_touch_lights_it_and_its_radius_holds_up_the_lumen_blocks() -> void:
	await _stage()
	check(get_tree().get_nodes_in_group("phase_blocks").size() == 13, "lumen runs are split into one block per tile")
	check(_solid_count() == 0 and not _first.is_lit(), "everything starts dark and open")
	await _walk_onto(_first)
	check(_first.is_lit() and not _second.is_lit(), "touching lights that lantern only")
	check(_solid_count() == 6, "the six blocks inside its radius are solid, the other run is not (%d)" % _solid_count())
	await physics_frames(ceili(_first.burn_time * 60.0) + 5)
	check(not _first.is_lit() and _solid_count() == 0, "when it burns out its blocks let go")


func test_dying_puts_every_lantern_out() -> void:
	await _stage()
	await _walk_onto(_first)
	_second.light()
	await physics_frames(2)
	player().die()
	await physics_frames(ceili(get_tree().current_scene.respawn_delay * 60.0) + 6)
	check(not _first.is_lit() and not _second.is_lit(), "a death puts the lanterns out")
	check(_solid_count() == 0, "and the lumen blocks with them")
