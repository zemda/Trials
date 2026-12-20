extends TrialsTest

const MAP := """name: T
origin: 0,0
map:
####################
#                  #
#  l   n   k   Q   #
#                  #
#  V   Y   U   N   #
#                  #
#  uuu             #
#S                F#
####################
objects:
@15,4 size=Vector2i(3,2)
"""


func test_reserved_characters_build_their_scenes() -> void:
	var result := LevelBuilder.build(MAP)
	if not check(result.errors.is_empty() and result.scene != null, "builds: %s" % ", ".join(result.errors)):
		return
	var level: Node = (result.scene as PackedScene).instantiate()
	var lantern: Node2D = level.get_node("Lights").get_child(0)
	check(lantern.position == Vector2(3 * 16 + 8, 3 * 16), "a lantern stands on the bottom edge of its cell (%s)" % lantern.position)
	check(level.get_node("Cogs").get_child_count() == 1 and level.get_node("Enemies").get_child_count() == 3, "cog and three enemies are placed")
	var shroud: Node2D = level.get_node("NullShroud")
	check(shroud.position == Vector2(15 * 16 + 24, 4 * 16 + 16), "a shroud is centred on its size (%s)" % shroud.position)
	var blocks := level.get_node("PhaseBlocks")
	check(blocks.get_child_count() == 1 and blocks.get_child(0).binding_script == LightBinding, "lumen blocks merge and follow the light binding")
	check(not level.has_node("PhaseController"), "lumen blocks alone add no phase controller")
	level.free()


func test_levels_without_the_new_objects_keep_their_nodes() -> void:
	var result := LevelBuilder.build("name: T\norigin: 0,0\nmap:\n######\n#    #\n# S F#\n######")
	var level: Node = (result.scene as PackedScene).instantiate()
	check(not level.has_node("Lights") and not level.has_node("Cogs"), "no empty containers for the new objects")
	level.free()


func test_catalog_orders_the_flags_and_keys() -> void:
	check(AbilityCatalog.flags_from("dash, glide, slam") == 7, "the first three abilities keep their bits")
	check(AbilityCatalog.flag(&"recall") == 8 and AbilityCatalog.flag(&"ward") == 16, "recall and ward follow")
	check(AbilityInputs.label(&"recall") == "X" and AbilityInputs.label(&"ward") == "F", "their default keys are registered")
	check(not InputMap.action_get_events(&"restart_checkpoint").any(func(e: InputEvent) -> bool: return e.is_match(InputMap.action_get_events(&"recall")[0])), "recall does not share the checkpoint key")


func test_a_reflected_shot_flies_back_and_stops_hitting_the_player() -> void:
	var shot: Projectile = load("res://nodes/projectile/Projectile.tscn").instantiate()
	add_child(shot)
	shot.velocity = Vector2(100.0, 0.0)
	shot.reflect(Vector2.LEFT, 1.3)
	check(shot.reflected and shot.velocity.is_equal_approx(Vector2(-130.0, 0.0)), "the shot turns around faster (%s)" % shot.velocity)
	check(shot.collision_mask & 2 == 0 and shot.collision_mask & 8 != 0, "it hits enemies and not the player")
	shot.free()
