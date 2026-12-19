class_name RopeBends
extends RefCounted

const MIN_BEND_RADIUS := 16.0
const MAX_CHANGES := 8
const MAX_CHAIN := 6
const SAMPLE_SPACING := 8.0
const MAX_SAMPLES := 8


class Bend:
	var position: Vector2
	var winding: int
	var body: Node2D
	var local: Vector2

	func _init(at: Vector2, turn: int, on: Node2D) -> void:
		position = at
		winding = turn
		body = on
		local = on.to_local(at)


var _bends: Array[Bend] = []
var _wrapped := 0.0
var _mask := 0


func _init(mask: int) -> void:
	_mask = mask


func is_empty() -> bool:
	return _bends.is_empty()


func points() -> PackedVector2Array:
	var positions := PackedVector2Array()
	for bend in _bends:
		positions.append(bend.position)
	return positions


func pivot(anchor: Vector2) -> Vector2:
	return _bends[-1].position if not _bends.is_empty() else anchor


func wrapped_length() -> float:
	return _wrapped


func clear() -> void:
	_bends.clear()
	_wrapped = 0.0


func update(space: PhysicsDirectSpaceState2D, anchor: Vector2, from: Vector2, to: Vector2, held_length: float) -> void:
	_follow_layers(anchor)
	var samples := clampi(ceili(from.distance_to(to) / SAMPLE_SPACING), 1, MAX_SAMPLES)
	for sample in range(1, samples + 1):
		var point := from.lerp(to, float(sample) / samples)
		for _change in MAX_CHANGES:
			if not (_try_unwrap(space, anchor, point) or _try_wrap(space, anchor, point, held_length)):
				break


func _follow_layers(anchor: Vector2) -> void:
	for i in _bends.size():
		var at := _where_now(_bends[i])
		if not at.is_finite():
			_bends.resize(i)
			break
		_bends[i].position = at
	_measure(anchor)


func _try_unwrap(space: PhysicsDirectSpaceState2D, anchor: Vector2, end: Vector2) -> bool:
	if _bends.is_empty():
		return false
	var last := _bends[-1]
	var previous := _bends[-2].position if _bends.size() > 1 else anchor
	var winding := _winding(previous, last.position, end)
	if winding == 0 or winding == last.winding:
		return false
	if TileCorners.segment_blocked(space, _mask, end, previous):
		return false
	_bends.pop_back()
	_measure(anchor)
	return true


func _try_wrap(space: PhysicsDirectSpaceState2D, anchor: Vector2, end: Vector2, held_length: float) -> bool:
	var target := pivot(anchor)
	var chain: Array[Bend] = []
	var from := end
	for _i in MAX_CHAIN:
		var hit := TileCorners.cast(space, _mask, from, target)
		if hit.is_empty():
			break
		var hit_point: Vector2 = hit.position
		if hit_point.distance_to(target) < TileCorners.MIN_WRAP_DISTANCE or hit_point.distance_to(from) < TileCorners.MIN_WRAP_DISTANCE:
			break
		var body := hit.collider as Node2D
		if body == null or not body.is_in_group("Wrappable"):
			break
		var layer := body as TileMapLayer
		if layer != null and not TileCorners.is_solid_near(layer, hit_point, TileCorners.CORNER_PUSH + 1.0):
			break
		var corner := hit_point + (hit.normal as Vector2) * TileCorners.CORNER_PUSH
		if layer != null:
			var found := TileCorners.find(space, _mask, layer, hit, from, target)
			if not found.is_empty():
				corner = found.position
		if corner.distance_to(target) < 1.0 or corner.distance_to(from) < 1.0:
			break
		chain.append(Bend.new(corner, 0, body))
		from = corner
	if chain.is_empty():
		return false

	var path := _wrapped
	var previous := target
	for i in range(chain.size() - 1, -1, -1):
		path += previous.distance_to(chain[i].position)
		previous = chain[i].position
	if held_length - path < MIN_BEND_RADIUS:
		return false
	for i in range(chain.size() - 1, -1, -1):
		var before := target if i == chain.size() - 1 else chain[i + 1].position
		var after := end if i == 0 else chain[i - 1].position
		var winding := _winding(before, chain[i].position, after)
		chain[i].winding = winding if winding != 0 else 1
		_bends.append(chain[i])
	_measure(anchor)
	return true


func _measure(anchor: Vector2) -> void:
	_wrapped = 0.0
	var previous := anchor
	for bend in _bends:
		_wrapped += previous.distance_to(bend.position)
		previous = bend.position


static func _where_now(bend: Bend) -> Vector2:
	if not is_instance_valid(bend.body) or not bend.body.is_inside_tree():
		return Vector2.INF
	var at := bend.body.to_global(bend.local)
	var layer := bend.body as TileMapLayer
	if layer != null and not (layer.collision_enabled and TileCorners.is_solid_near(layer, at, TileCorners.CORNER_PUSH + 1.0)):
		return Vector2.INF
	return at


static func _winding(before: Vector2, corner: Vector2, after: Vector2) -> int:
	return signi(int(signf((corner - before).cross(after - corner))))
