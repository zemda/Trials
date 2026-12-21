extends TrialsTest

const ROOM := "res://levels/shade_room/ShadeRoom.tscn"
const FLOOR_Y := 176.0
const AXIS_X := 26.5 * 16.0

var _shade: Shade
var _gate: SwitchBarrier
var _deaths := [0]


func _stage() -> void:
	await load_level(ROOM)
	_shade = get_tree().get_first_node_in_group("plate_pressers")
	_gate = get_tree().current_scene.find_children("*", "SwitchBarrier", true, false)[0]
	_deaths[0] = 0
	player().player_death.connect(func() -> void: _deaths[0] += 1)


func _stand_at(column: float) -> void:
	player().global_position = Vector2(column * 16.0, FLOOR_Y - 1.0)
	player().velocity = Vector2.ZERO
	await physics_frames(8)


func test_it_mirrors_the_player_and_dies_where_the_mirror_meets_a_hazard() -> void:
	await _stage()
	await _stand_at(16.5)
	check(_shade.is_active(), "the shade wakes when the player is inside its room")
	check_near(_shade.body_rect().get_center().x, 2.0 * AXIS_X - player().global_position.x, 1.0, "it stands at the mirrored x")
	check_near(_shade.body_rect().end.y - player().global_position.y, 2.5, 1.0, "and at the player's height")
	check(_deaths[0] == 0, "a safe spot on both sides is harmless")
	await _stand_at(12.5)
	check(_deaths[0] == 1, "the shade walking into its own pit kills the player on safe ground (%d)" % _deaths[0])


func test_touching_the_shade_kills() -> void:
	await _stage()
	await _stand_at(26.3)
	check(_deaths[0] == 1, "meeting the shade at the axis kills (%d)" % _deaths[0])
