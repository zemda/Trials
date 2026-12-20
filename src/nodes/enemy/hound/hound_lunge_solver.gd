class_name HoundLungeSolver
extends RefCounted

const PREDICT_TICKS := 150
const LUNGE_MIN_AIM := 6.0
const LUNGE_MIN_FLIGHT := 0.15

var _hound: Hound
var _key := Vector4.INF
var _safe := false
var _launch := Vector2.ZERO


func _init(hound: Hound) -> void:
	_hound = hound


func locked() -> Vector2:
	return _launch


func predicted_spot() -> Vector2:
	var player := _hound.target()
	if player == null:
		return _hound.global_position
	var at := player.global_position
	if _hound.player_on_floor(player) or _hound.player_hanging(player) or _hound.path_finder() == null:
		return at
	var graph := _hound.path_finder().graph_for(_hound.get_movement_profile())
	if graph == null:
		return at
	var tiles := graph.snapshot
	var map := _hound.path_finder().tile_map
	var body := _hound.player_body(player)
	var feet := body.end.y - at.y
	var head := body.position.y - at.y
	var half := body.size.x * 0.5 - 1.0
	var predicted_velocity := player.velocity
	var gravity := float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0))
	var data = player.get("movement_data")
	if data != null:
		gravity *= data.gravity_scale
	var dt := 1.0 / Engine.physics_ticks_per_second
	for tick in PREDICT_TICKS:
		predicted_velocity.y += gravity * dt
		var next := at + predicted_velocity * dt
		if predicted_velocity.x != 0.0:
			var side := signf(predicted_velocity.x) * (half + 1.0)
			if _blocked(tiles, map, Vector2(next.x + side, next.y + feet - 2.0)) \
					or _blocked(tiles, map, Vector2(next.x + side, next.y + head + 2.0)):
				next.x = at.x
				predicted_velocity.x = 0.0
		if predicted_velocity.y < 0.0 and (_blocked(tiles, map, Vector2(next.x - half, next.y + head)) \
				or _blocked(tiles, map, Vector2(next.x + half, next.y + head))):
			next.y = at.y
			predicted_velocity.y = 0.0
		if predicted_velocity.y > 0.0:
			for side in [-half, half]:
				var below := Vector2(next.x + side, next.y + feet)
				if _blocked(tiles, map, below) and not _blocked(tiles, map, Vector2(at.x + side, at.y + feet)):
					var cell := map.local_to_map(map.to_local(below))
					var top := map.to_global(map.map_to_local(cell)).y - map.tile_set.tile_size.y * 0.5
					return Vector2(next.x, top - feet)
		at = next
	return at


func _blocked(tiles: TileSnapshot, map: TileMapLayer, point: Vector2) -> bool:
	return tiles.is_blocked(map.local_to_map(map.to_local(point)))



func aim_for(player: Player, direction: int) -> Vector2:
	var along := (player.global_position.x - _hound.global_position.x) * direction
	var drift := player.velocity.x * direction
	var aim := along + drift * (_hound.lunge_warning + LUNGE_MIN_FLIGHT)
	if aim > _hound.lunge_speed * LUNGE_MIN_FLIGHT:
		if drift >= _hound.lunge_speed * 0.9:
			return Vector2.INF
		aim = (along + drift * _hound.lunge_warning) / (1.0 - drift / _hound.lunge_speed)
	if aim > _hound.lunge_range:
		return Vector2.INF
	aim = maxf(aim, LUNGE_MIN_AIM)
	var flight := maxf(aim / _hound.lunge_speed, LUNGE_MIN_FLIGHT)
	return Vector2(direction * aim / flight, -_hound.get_movement_profile().gravity * flight * 0.5)


func lock(player: Player) -> void:
	var launch := aim_for(player, _hound.lunge_direction) if player != null else Vector2.INF
	if not launch.is_finite():
		launch = Vector2(_hound.lunge_direction * _hound.lunge_speed, -_hound.get_movement_profile().gravity * LUNGE_MIN_FLIGHT * 0.5)
	_launch = launch


func lands(launch: Vector2, player: Player) -> bool:
	var key := Vector4(_hound.global_position.x, _hound.global_position.y, launch.x, launch.y)
	if key == _key:
		return _safe
	_key = key
	_safe = _flight_lands(launch, _hound.player_body(player))
	return _safe


func _flight_lands(launch: Vector2, body: Rect2) -> bool:
	if _hound.path_finder() == null:
		return true
	var profile := _hound.get_movement_profile()
	var graph := _hound.path_finder().graph_for(profile)
	if graph == null:
		return true
	var map := _hound.path_finder().tile_map
	var flight := JumpTrajectory.simulate(profile, launch, 8.0, _hound.lunge_ticks())
	var ahead := Vector2(signf(launch.x) * _hound.radius(), 0.0)
	var above := Vector2(0.0, -_hound.radius() - 1.0)
	var below := Vector2(0.0, _hound.radius() + 1.0)
	var points := flight.positions
	for i in range(1, points.size()):
		var point := _hound.global_position + points[i]
		if _blocked(graph.snapshot, map, point + above):
			return false
		if Hound.circle_hits(point, _hound.radius(), body) or _blocked(graph.snapshot, map, point + ahead):
			return true
		if points[i].y > points[i - 1].y and _blocked(graph.snapshot, map, point + below):
			return true
	return false

