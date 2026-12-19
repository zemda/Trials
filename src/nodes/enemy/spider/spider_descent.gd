class_name SpiderDescent
extends RefCounted
## One trip down a thread and back up: the straight line the body travels, how far along it is, and how it turns on the way.

const ROTATE_DISTANCE := 20.0
const CLIMB_TURN := 18.0
const LAND_DISTANCE := 22.0
const PROBE_TAIL := 6.0
const BOUNCE := 3.0
const BOUNCE_RATE := 6.0
const BOUNCE_HZ := 3.0

var top := Vector2.ZERO
var way := Vector2.DOWN
var length := 0.0
var travel := 0.0
var start_angle := 0.0
var top_angle := 0.0
var land_angle := 0.0
var landing := false
var from_floor := false
var turn := 0.0
var climbed := 0.0
var climb_speed := 70.0
var hang_ticks := 0
var bounce := 0.0
var bounce_amp := 0.0
var sway := 0.0
var replanting := false
var probe_end := Vector2.ZERO
var to_perch := 0
var to_s := 0.0


func begin(from: Vector2, span: float, toward: Vector2, angle: float, surface_angle: float) -> void:
	top = from
	way = toward
	length = span
	travel = 0.0
	start_angle = angle
	top_angle = surface_angle
	landing = false
	from_floor = false
	turn = 0.0
	climbed = 0.0
	bounce = 0.0
	probe_end = from + toward * (span + PROBE_TAIL)
	replanting = false


func hub() -> Vector2:
	return top + way * (travel - bounce)


func begin_hang(speed: float, room: float) -> void:
	sway = room
	bounce = 0.0
	bounce_amp = minf(BOUNCE, speed * 0.008)


func begin_climb(climb_turn: float) -> void:
	climbed = 0.0
	bounce = 0.0
	turn = climb_turn


func dropping_angle(down: float) -> float:
	var angle := lerp_angle(start_angle, down, smoothstep(0.0, ROTATE_DISTANCE, travel))
	if landing:
		angle = lerp_angle(angle, land_angle, smoothstep(length - LAND_DISTANCE, length, travel))
	return angle


func climbing_angle(down: float, face: float) -> float:
	var angle: float
	if from_floor:
		angle = lerp_angle(land_angle, down - PI * face, smoothstep(0.0, CLIMB_TURN, climbed))
	elif turn != 0.0:
		angle = down - PI * turn * smoothstep(0.0, CLIMB_TURN, climbed)
	else:
		return lerp_angle(top_angle, down, smoothstep(0.0, ROTATE_DISTANCE, travel))
	return lerp_angle(angle, top_angle, 1.0 - smoothstep(0.0, ROTATE_DISTANCE, travel))


## Whether its legs take the thread hand over hand, which it does once it climbs head-up.
func gripping() -> bool:
	return travel > ROTATE_DISTANCE and (from_floor or (turn != 0.0 and climbed >= CLIMB_TURN * 0.6))


## Whether the feet already reach for the places at the top.
func near_top() -> bool:
	return travel <= ROTATE_DISTANCE and (from_floor or turn != 0.0)


## The way to turn head-up for the climb that keeps the body out of the tiles, 0 to climb head-down.
func plan_turn(senses: SpiderSenses, face: float, down: float) -> float:
	if length < ROTATE_DISTANCE * 2.0 + CLIMB_TURN:
		return 0.0
	for sign_ in [face, -face]:
		var clear := true
		for f in [0.25, 0.5, 0.75, 1.0]:
			var hub_at: Vector2 = top + way * (length - CLIMB_TURN * f)
			if not senses.body_clear(hub_at, down - PI * sign_ * smoothstep(0.0, 1.0, f), face):
				clear = false
				break
		if clear:
			return sign_
	return 0.0
