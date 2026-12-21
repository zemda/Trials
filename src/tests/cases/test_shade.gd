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


func test_the_shade_is_asleep_outside_its_room() -> void:
	await _stage()
	await _stand_at(5.5)
	check(not _shade.is_active() and _shade.press_rect() == Rect2(), "outside the room it is gone and presses nothing")


func test_the_shade_presses_the_plate_on_its_side() -> void:
	await _stage()
	await _stand_at(23.5)
	await physics_frames(120)
	check(not _gate.is_open(), "the gate stays shut while nothing stands on the plate")
	await _stand_at(16.5)
	await physics_frames(30)
	check(_gate.is_open(), "the player standing on the mirror image of the plate opens the gate")


func test_the_shroud_takes_every_ability_while_inside_and_gives_them_back() -> void:
	await _stage()
	player().abilities.set_all(AbilityCatalog.flags_from("dash,glide"))
	check(player().abilities.has(PlayerAbilities.DASH), "dash works outside the veil")
	await _stand_at(6.5)
	check(player().abilities.is_suppressed() and not player().abilities.has(PlayerAbilities.DASH)
			and not player().abilities.has(PlayerAbilities.GLIDE), "inside the veil nothing is usable")
	player().die()
	await physics_frames(150)
	check(not player().abilities.is_suppressed() and player().abilities.has(PlayerAbilities.DASH),
			"a death in the veil leaves it behind")


func test_only_hazards_on_the_shades_side_are_drawn_in_silver() -> void:
	await _stage()
	var silver := 0
	var plain := 0
	for node in get_tree().get_nodes_in_group("hazards"):
		var sprite := node.get_parent().get_node("Sprite2D") as Sprite2D
		if sprite.material == Shade.SILVER:
			silver += 1
			check(sprite.global_position.x > AXIS_X, "silver hazards stand on the shade's half")
		else:
			plain += 1
	check(silver == 1 and plain == 1, "the right pit is silver, the left one is not (%d silver, %d plain)" % [silver, plain])


func test_the_shade_is_drawn_with_the_sprite_when_the_rig_is_off() -> void:
	GameOptions.set_rig_enabled(false)
	await _stage()
	await _stand_at(16.5)
	var sprite := _shade.get_node("View").get_child(0) as Sprite2D
	check(sprite != null and sprite.visible and sprite.texture != null, "the sprite shade is visible")
	check_near(sprite.global_position.x, _shade.body_rect().get_center().x, 1.0, "and stands on the shade")
	GameOptions.set_rig_enabled(true)


func test_a_level_axis_hangs_the_shade_upside_down_under_the_floor() -> void:
	await _stage()
	var below: Shade = load("res://nodes/enemy/shade/shade.tscn").instantiate()
	below.axis = Shade.LEVEL
	below.size = Vector2i(6, 8)
	below.position = Vector2(6.5 * 16.0, FLOOR_Y)
	_shade.add_sibling(below)
	await _stand_at(6.5)
	check(below.is_active(), "the level shade wakes when the player is above its axis")
	check_near(below.body_rect().get_center().x, player().global_position.x, 1.0, "it stands right under the player")
	var axis_y := FLOOR_Y + 8.0
	check_near(below.body_rect().get_center().y, 2.0 * axis_y - (player().global_position.y - 13.0), 1.0, "it hangs head down, mirrored through the floor's middle")
	check(below.body_rect().position.y > axis_y, "wholly below the axis")
	check(_deaths[0] == 0, "the floor keeps the two apart")
	below.queue_free()
