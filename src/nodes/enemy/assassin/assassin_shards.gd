class_name AssassinShards
extends RefCounted
## what is left of the heart: two halves and its chips, they fly as far as the blast reaches

const COUNT := 10
const HALVES := 2
const DROPS: PackedVector2Array = [Vector2(0.9, 1.3), Vector2(2.1, 1.9)]
## angles and speeds, half a turn is straight ahead and speeds are shares of the reach a second
const FAN := Vector2(-0.35, 3.5)
const SPEEDS := Vector2(5.2, 9.0)
const GRAVITY := 700.0
## share of its speed a half and a chip keep in a second
const DRAG := Vector2(0.6, 0.02)
const BOUNCE := 0.35
const SLIDES := 0.55
const RESTS := 40.0
const ROLLS := 0.3
## a chip faster than this is drawn as a streak (px/s), so much longer and at most so long
const FAST := 110.0
const LONGER := 0.012
const LONGEST := 4.0
const HIGH := Vector2(2.4, 1.4)
const PUFFS := 14
const WAVE := 0.13
const WAVE_STEP := 9.0

var _figure: CreatureFigure
var _at := PackedVector2Array()
## a shard at rest has none
var _rate := PackedVector2Array()
var _turns := PackedFloat32Array()
var _from := Vector2.ZERO
var _reach := 0.0
var _wave := 0.0


func _init(figure: CreatureFigure, heart: Vector2, way: float, reach: float, ground: float, crumbs: Crumbs, dice: RandomNumberGenerator) -> void:
	_figure = figure
	_from = heart
	_reach = reach
	_turns.resize(COUNT)
	for i in COUNT:
		var fan := DROPS[i] if i < HALVES else Vector2(lerpf(FAN.x, FAN.y, (i - HALVES + dice.randf_range(0.2, 0.8)) / (COUNT - HALVES)),
				dice.randf_range(SPEEDS.x, SPEEDS.y))
		var out := Vector2(-cos(fan.x) * way, -sin(fan.x))
		_at.append(heart + out * (2.0 if i < HALVES else 6.0))
		_rate.append(out * fan.y * reach)
		_lay(i)
		figure.cut_part(AssassinBody.Part.SHARD + i)
	for i in PUFFS:
		var out := Vector2.from_angle(TAU * (i + dice.randf()) / PUFFS)
		crumbs.drop(heart + out * 6.0, out * reach * dice.randf_range(2.5, 6.0), dice.randf_range(0.14, 0.26), ground, 0.15)


func step(probe: TerrainProbe, delta: float) -> void:
	var keep := Vector2(pow(DRAG.x, delta), pow(DRAG.y, delta))
	for i in COUNT:
		if _rate[i] != Vector2.ZERO:
			_fly(i, probe, keep.x if i < HALVES else keep.y, delta)
			_lay(i)


func blow(probe: TerrainProbe, since: float, ground: float, crumbs: Crumbs, dice: RandomNumberGenerator) -> void:
	while _wave < minf(since / WAVE, 1.0) * _reach:
		_wave += WAVE_STEP
		for way: float in [-1.0, 1.0]:
			var at := Vector2(_from.x + way * _wave, ground)
			if probe.cast(at + Vector2(0.0, -6.0), at + Vector2(0.0, 4.0)) != null:
				crumbs.drop(at, Vector2(way * dice.randf_range(20.0, 70.0), dice.randf_range(-90.0, -30.0)), 0.45, at.y)


func _fly(i: int, probe: TerrainProbe, keep: float, delta: float) -> void:
	var rate := _rate[i] * keep + Vector2(0.0, GRAVITY * delta)
	var from := _at[i]
	var to := from + rate * delta
	var high := HIGH.x if i < HALVES else HIGH.y
	var hit := probe.cast(from, to + Vector2(0.0, high))
	if hit != null and hit.normal.y < -0.5:
		to.y = hit.point.y - high
		rate = Vector2(rate.x * SLIDES, -rate.y * BOUNCE)
		if rate.length_squared() < RESTS * RESTS:
			rate = Vector2.ZERO
	elif hit != null:
		to = from
		rate = rate.bounce(hit.normal) * BOUNCE
	_turns[i] += (to.x - from.x) * ROLLS
	_at[i] = to
	_rate[i] = rate


func _lay(i: int) -> void:
	var fast := _rate[i].length()
	if i < HALVES or fast < FAST:
		_figure.place(AssassinBody.Part.SHARD + i, _at[i], _turns[i])
	else:
		_figure.place(AssassinBody.Part.SHARD + i, _at[i], _rate[i].angle(), Vector2(minf(1.0 + (fast - FAST) * LONGER, LONGEST), 1.0))
