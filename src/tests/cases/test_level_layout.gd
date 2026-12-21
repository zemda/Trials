extends TrialsTest

const PLAYER_BOX := Rect2(-7.0, -28.0, 14.0, 31.0)
## How far a flag's pole may end above or below the top of the tile it stands on.
const FLAG_REST := 4.0

static var _read: Array[LevelLayout] = []


func _layouts() -> Array[LevelLayout]:
	if _read.is_empty():
		for level in LevelCatalog.levels:
			_read.append(LevelLayout.read(level.path))
	return _read


func _at(point: Vector2) -> String:
	return "(%d, %d)" % [roundi(point.x), roundi(point.y)]


func _player_at(origin: Vector2) -> Rect2:
	return Rect2(PLAYER_BOX.position + origin, PLAYER_BOX.size)


func test_every_checkpoint_flag_stands_on_a_tile_and_respawns_in_the_open() -> void:
	for layout in _layouts():
		for checkpoint in layout.checkpoints:
			var base: Vector2 = checkpoint.base
			var label := "%s %s %s" % [layout.level_name(), checkpoint.name, _at(checkpoint.origin)]
			check(layout.is_solid(base + Vector2(0.0, FLAG_REST)) and not layout.is_solid(base - Vector2(0.0, FLAG_REST)),
					"%s: the pole ends on the top of a tile, not in it or above it (base %s)" % [label, _at(base)])
			check(not layout.overlaps_solid(_player_at(checkpoint.origin)),
					"%s: a player respawned there is not stuck in a tile" % label)


func test_spawn_exits_hooks_teleports_and_enemies_are_in_the_open_inside_the_level() -> void:
	for layout in _layouts():
		var level := layout.level_name()
		var spots: Array[Array] = [["the spawn", layout.spawn]]
		check(not layout.overlaps_solid(_player_at(layout.spawn)), "%s: the player spawns in the open" % level)
		check(not layout.exits.is_empty(), "%s has an exit" % level)
		for exit in layout.exits:
			spots.append(["the exit", exit])
		for checkpoint in layout.checkpoints:
			spots.append([checkpoint.name, checkpoint.origin])
		for hook in layout.hook_points:
			spots.append([hook.name + " face", hook.face])
		for teleport in layout.teleports:
			spots.append_array([[teleport.name, teleport.at], [teleport.name + " happy landing", teleport.happy], [teleport.name + " sad landing", teleport.sad]])
		for spot in spots:
			check(not layout.is_solid(spot[1]), "%s: %s %s is not inside a tile" % [level, spot[0], _at(spot[1])])
			check(layout.bounds.has_point(spot[1]), "%s: %s %s is inside the level bounds %s" % [level, spot[0], _at(spot[1]), layout.bounds])
		for enemy in layout.enemies:
			var body: Rect2 = enemy.body
			var inner := body.grow(-1.0) if body.size.x > 2.0 and body.size.y > 2.0 else body
			check(not layout.overlaps_solid(inner),"%s: %s %s is not inside a tile" % [level, enemy.name, _at(body.get_center())])
			check(layout.bounds.has_point(body.get_center()), "%s: %s %s is inside the level bounds" % [level, enemy.name, _at(body.get_center())])


func test_exit_art_stands_in_the_open() -> void:
	for layout in _layouts():
		for rect in layout.exit_art:
			check(not layout.overlaps_solid(rect), "%s: the exit art %s is inside a tile" % [layout.level_name(), rect])
			var held := 0
			for i in 9:
				if layout.is_solid(Vector2(rect.position.x + rect.size.x * (i + 0.5) / 9.0, rect.end.y)):
					held += 1
			check(held >= 6, "%s: the exit art %s stands on %d of 9 floor samples" % [layout.level_name(), rect, held])


func test_every_teleport_outcome_lands_on_standable_ground() -> void:
	for layout in _layouts():
		for teleport in layout.teleports:
			for outcome in ["happy", "sad"]:
				var label := "%s %s %s landing %s" % [layout.level_name(), teleport.name, outcome, _at(teleport[outcome])]
				var box := _player_at(teleport[outcome])
				var fall := layout.drop(box)
				check(fall < INF, "%s: a player dropped there lands before the kill line" % label)
				if fall < INF:
					var resting := Rect2(box.position + Vector2(0.0, fall), box.size)
					check(not layout.touches_hazard(resting.grow(1.0)), "%s: and does not land on spikes (%.0f px below)" % [label, fall])


func test_nothing_is_placed_below_the_kill_line() -> void:
	for layout in _layouts():
		for thing in layout.placed:
			check(thing.at.y < layout.kill_y, "%s: %s %s is above the kill line at %.0f" % [layout.level_name(), thing.name, _at(thing.at), layout.kill_y])
