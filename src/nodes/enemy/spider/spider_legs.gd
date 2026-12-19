class_name SpiderLegs
extends SpiderLegRig
## Where the feet plant and when they step.

const GROUP: Array[int] = [0, 1, 0, 1, 1, 0, 1, 0]
const LEAD := 6.0
const SETTLE := 0.75
const LIFT_BLEND := 6.0
const HIDDEN := 3.0
const SHORTEST := 6.0

var planted_u := PackedFloat64Array()
var from_u := PackedFloat64Array()
var to_u := PackedFloat64Array()
var from_point := PackedVector2Array()
var from_air := PackedByteArray()
var cut := PackedByteArray()
var _bend_point := PackedVector2Array()
var step_time := PackedFloat32Array()
var step_duration := PackedFloat32Array()
var step_height := PackedFloat32Array()
var _rest := PackedFloat64Array()
var turn := 0


func _init() -> void:
	super()
	planted_u.resize(COUNT)
	from_u.resize(COUNT)
	to_u.resize(COUNT)
	from_point.resize(COUNT)
	from_air.resize(COUNT)
	cut.resize(COUNT)
	_bend_point.resize(COUNT)
	step_time.resize(COUNT)
	step_duration.resize(COUNT)
	step_height.resize(COUNT)
	_rest.resize(COUNT)


func plant_all(s_body: float) -> void:
	for i in COUNT:
		_plant(i, surface.rest_u(s_body, i))


## Advances steps and starts the next group's; s_ahead is where the body will be when a step started now lands.
func update_surface(body: Vector2, s_body: float, s_ahead: float, direction: int, moving: bool, duration: float, delta: float) -> void:
	var stepping := false
	for i in COUNT:
		if mode[i] != Mode.STEPPING:
			continue
		step_time[i] += delta
		if step_time[i] >= step_duration[i]:
			_plant(i, to_u[i])
		else:
			stepping = true
	if not stepping:
		surface.rest_places(s_body, _rest)
		for g in [turn, 1 - turn]:
			if _group_needs_step(g, body, direction, moving):
				_start_group(g, body, s_ahead, direction, moving, duration)
				turn = 1 - g
				break
	for i in COUNT:
		if mode[i] == Mode.STEPPING:
			foot[i] = _step_position(i)


func _plant(i: int, u: float) -> void:
	mode[i] = Mode.PLANTED
	planted_u[i] = u
	hint[i] = surface.edge_at(u, hint[i])
	foot[i] = surface.point_at(u, hint[i])


func _error(i: int, direction: int) -> float:
	return surface.u_delta(_rest[i], planted_u[i]) * direction


func _group_needs_step(g: int, body: Vector2, direction: int, moving: bool) -> bool:
	for i in COUNT:
		if GROUP[i] != g or mode[i] != Mode.PLANTED:
			continue
		if (body - foot[i]).dot(surface.normals[hint[i]]) < HIDDEN:
			return true
		var error := _error(i, direction)
		if moving and (error < -LEAD or error > LEAD * 2.5):
			return true
		if not moving and absf(error) > SETTLE:
			return true
	return false


func _start_group(g: int, body: Vector2, s_ahead: float, direction: int, moving: bool, duration: float) -> void:
	for i in COUNT:
		if GROUP[i] != g or mode[i] != Mode.PLANTED:
			continue
		if absf(_error(i, direction)) <= SETTLE and not moving and (body - foot[i]).dot(surface.normals[hint[i]]) >= HIDDEN:
			continue
		var target: float = surface.rest_u(s_ahead + (direction * LEAD if moving else 0.0), i)
		_begin_step(i, target, duration)


func _begin_step(i: int, target: float, duration: float) -> void:
	from_air[i] = 0 if mode[i] == Mode.PLANTED else 1
	from_u[i] = planted_u[i]
	from_point[i] = foot[i]
	to_u[i] = target
	cut[i] = 1 if from_air[i] == 0 and _cuts_inside_corner(i) else 0
	var span: float = absf(surface.u_delta(from_u[i], to_u[i])) if from_air[i] == 0 else foot[i].distance_to(surface.point_at(target, surface.edge_at(target, hint[i])))
	step_height[i] = clampf(1.0 + span * 0.2, 1.5, 3.5)
	step_time[i] = 0.0
	step_duration[i] = duration
	mode[i] = Mode.STEPPING


## Whether the step crosses an inside corner, where the foot swings through the air on a curve instead of into the corner.
func _cuts_inside_corner(i: int) -> bool:
	var middle_u: float = surface.wrap_u(from_u[i] + surface.u_delta(from_u[i], to_u[i]) * 0.5)
	var edge: int = surface.edge_at(middle_u, hint[i])
	_bend_point[i] = surface.point_at(middle_u, edge)
	var landing: Vector2 = surface.point_at(to_u[i], surface.edge_at(to_u[i], edge))
	return ((from_point[i] + landing) * 0.5 - _bend_point[i]).dot(surface.lift_normal_at(middle_u, edge, LIFT_BLEND)) > 0.5


func _step_position(i: int) -> Vector2:
	var t := clampf(step_time[i] / step_duration[i], 0.0, 1.0)
	var eased := t * t * (3.0 - 2.0 * t)
	var lift := sin(t * PI) * step_height[i]
	if cut[i] == 1:
		var along: float = surface.wrap_u(from_u[i] + surface.u_delta(from_u[i], to_u[i]) * eased)
		hint[i] = surface.edge_at(along, hint[i])
		var end: Vector2 = surface.point_at(to_u[i], surface.edge_at(to_u[i], hint[i]))
		var curve := from_point[i].lerp(_bend_point[i], eased).lerp(_bend_point[i].lerp(end, eased), eased)
		return curve + surface.lift_normal_at(along, hint[i], LIFT_BLEND) * lift
	if from_air[i] == 1:
		hint[i] = surface.edge_at(to_u[i], hint[i])
		var landing: Vector2 = surface.point_at(to_u[i], hint[i])
		return from_point[i].lerp(landing, eased) + surface.lift_normal_at(to_u[i], hint[i], LIFT_BLEND) * lift
	var u: float = surface.wrap_u(from_u[i] + surface.u_delta(from_u[i], to_u[i]) * eased)
	hint[i] = surface.edge_at(u, hint[i])
	return surface.point_at(u, hint[i]) + surface.lift_normal_at(u, hint[i], LIFT_BLEND) * lift


## The rear pair on the side it walks to leads the next step.
func lead(direction: int) -> void:
	turn = GROUP[3 if direction > 0 else 0]


## How far the stepping feet lift the body.
func bob() -> float:
	var lift := 0.0
	for i in COUNT:
		if mode[i] == Mode.STEPPING:
			lift += sin(PI * step_time[i] / step_duration[i]) * 0.22
	return lift


func release(i: int) -> void:
	mode[i] = Mode.FREE


## Lifts the front pair off the ground.
func raise_front(forward: bool) -> void:
	var front := 0 if forward else 3
	release(front)
	release(front + 4)


func release_all() -> void:
	for i in COUNT:
		mode[i] = Mode.FREE


## Free feet ease towards their targets, each drawn in towards `anchor` while it, or near tiles the leg to it, is inside a tile.
func update_free(targets: PackedVector2Array, anchor: Vector2, rate: float, delta: float, near_tiles: bool) -> void:
	var follow := 1.0 - exp(-rate * delta)
	for i in COUNT:
		if mode[i] != Mode.FREE:
			continue
		var target := targets[i]
		if surface != null:
			for n in 14:
				if not surface.is_solid(target) and not (near_tiles and _crosses(hip[i], target, side[i])):
					break
				target = target.move_toward(anchor, 2.0)
		foot[i] = foot[i].lerp(target, follow)
		var out := foot[i] - hip[i]
		if out.length_squared() < SHORTEST * SHORTEST:
			foot[i] = hip[i] + (out if out.length_squared() > 0.01 else hip[i] - anchor).normalized() * SHORTEST
		if near_tiles:
			for n in 6:
				if not _crosses(hip[i], foot[i], side[i]):
					break
				foot[i] = foot[i].move_toward(anchor, 1.0)


func _crosses(from: Vector2, to: Vector2, toward: float) -> bool:
	var joint := knee(from, to, toward)
	var end := reached_foot(from, to, toward)
	for k in range(1, 9):
		if surface.is_solid(from.lerp(joint, k / 8.0)) or surface.is_solid(joint.lerp(end, k / 8.0)):
			return true
	return false


## Free feet step back onto their rest places, near group first.
func replant(s_body: float, duration: float) -> void:
	for i in COUNT:
		if mode[i] == Mode.FREE:
			var target: float = surface.rest_u(s_body, i)
			_begin_step(i, target, duration + (0.05 if GROUP[i] == 1 else 0.0))


func settled() -> bool:
	for i in COUNT:
		if mode[i] != Mode.PLANTED:
			return false
	return true
