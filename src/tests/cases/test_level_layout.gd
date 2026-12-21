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
