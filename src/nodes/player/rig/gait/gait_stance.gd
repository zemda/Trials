class_name GaitStance
extends RefCounted

## both feet are in place or hang over a drop there
var settled := false
## how far the front foot goes to stop him, signed (px)
var brace := 0.0

var _settings: GaitSettings
var _ground: FootholdSearch
var _feet: Array[GaitFoot]
var _brace_left := 0.0


func _init(settings: GaitSettings, ground: FootholdSearch, feet: Array[GaitFoot]) -> void:
	_settings = settings
	_ground = ground
	_feet = feet


func give_up() -> void:
	settled = false
	brace = 0.0
	_brace_left = 0.0


func brake(stop: float, stand: Vector2, rests: PackedFloat32Array, carried: Vector2, delta: float) -> void:
	settled = false
	_brace_left = _settings.brace_time
	for side in 2:
		_step_to(side, _place(stop, rests[side]), stand, _settings.brace_tolerance, _settings.brake_time, carried, delta)


## one foot at a time, the further one first, the other only if that one has nowhere better to go
## a foot out of reach does not wait, one in the air already is led to its place
func keep(stand: Vector2, rests: PackedFloat32Array, velocity: float, carried: Vector2, delta: float) -> void:
	_brace_left -= delta
	var braced := _brace_left > 0.0
	if not braced:
		brace = 0.0
	var worst := 0 if _off(0, stand.x, rests) > _off(1, stand.x, rests) else 1
	var shoved := absf(velocity) > _settings.drift_speed
	var ahead := signf(velocity) * _settings.drift_step * 0.5 if shoved else 0.0
	var enough := _settings.drift_step if shoved else _settings.settle_tolerance
	var stuck := false
	for side in 2:
		var foot := _feet[side]
		var place := _place(stand.x, rests[side]) + ahead
		var tolerance := INF
		if foot.swings:
			tolerance = _settings.brace_tolerance
		elif foot.taut or not braced and side == worst and not _feet[1 - side].swings:
			tolerance = enough
		if _step_to(side, place, stand, tolerance, _settings.settle_time, carried, delta):
			stuck = true
	if stuck:
		var place := _place(stand.x, rests[1 - worst]) + ahead
		_step_to(1 - worst, place, stand, enough, _settings.settle_time, carried, delta)
	settled = not braced and not _feet[0].swings and not _feet[1].swings


func put_down(side: int, x: float, stand: Vector2) -> void:
	var hold := _ground.near(x, stand)
	if hold != null:
		_feet[side].stand_on(hold)
	else:
		_feet[side].hang(Vector2(x, stand.y + GaitFoot.HANG), Vector2.ZERO, 1.0)


func _place(x: float, rest: float) -> float:
	return x + rest + (brace if rest * brace > 0.0 else 0.0)


func _off(side: int, x: float, rests: PackedFloat32Array) -> float:
	return absf(_feet[side].position.x - x - rests[side])


## true when it is off its place but already on the ground nearest to that
func _step_to(side: int, x: float, stand: Vector2, tolerance: float, time: float, carried: Vector2, delta: float) -> bool:
	var foot := _feet[side]
	if foot.stands and absf(foot.position.x - x) <= tolerance:
		return false
	var hold := _ground.near(x, stand)
	if hold == null:
		if not foot.stands or absf(foot.position.x - stand.x) > _settings.leg_reach:
			foot.hang(Vector2(x, stand.y + GaitFoot.HANG), carried, delta)
		return false
	if foot.stands and absf(foot.position.x - hold.point.x) <= tolerance:
		return true
	var late := foot.progress >= GaitFoot.AIM_UNTIL
	if not foot.swings or late and absf(foot.goal.point.x - hold.point.x) > tolerance:
		foot.swing_to(hold, _settings.settle_lift)
	elif not late:
		foot.redirect(hold)
	foot.swing(delta / time)
	return false
