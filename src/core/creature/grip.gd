class_name Grip
extends RefCounted
## a hand under a ceiling: it holds, hangs loose, or feels its way back to where it held

## how far a ceiling is looked for (px)
const ABOVE := 24.0
const BELOW := 4.0
const ASIDE := 16
## where it pats the ceiling on its way back: how far beside its hold (px), and at which share of the way
const PATS: PackedVector2Array = [Vector2(3.4, 0.5), Vector2(-2.4, 0.76), Vector2(0.0, 1.0)]
const DIP := 2.6

var position := Vector2.ZERO
var holds := false
## share of its way back
var found := 0.0

var _probe: TerrainProbe
var _half := 0.0
var _hold := TerrainProbe.Contact.new()
var _from := Vector2.ZERO


## half is how much room the hand needs to both sides
func _init(probe: TerrainProbe, half: float) -> void:
	_probe = probe
	_half = half


## it holds the underside at x, or the nearest one towards the place it hangs over
func take(x: float, over: Vector2) -> void:
	look_for(x, over)
	holds = true
	ride()


## where it will hold next, height is that of a ceiling where there is none
func look_for(x: float, over: Vector2, height := 5.0) -> void:
	_from = position
	found = 0.0
	var inward := signf(over.x - x)
	for n in ASIDE:
		var at := x + inward * n
		if _underside(at - inward * _half, over) == null:
			continue
		var hit := _underside(at, over)
		if hit != null:
			_hold.keep(hit)
			return
	_hold.point = Vector2(x, over.y - height)
	_hold.carrier = null


func ride() -> void:
	if holds:
		position = _hold.follow()


## there is no ceiling, something carries it
func hold_air(at: Vector2) -> void:
	_hold.point = at
	_hold.carrier = null
	position = at
	holds = true


func let_go() -> void:
	holds = false
	found = 0.0


## lost is how unsure it is of the way, from 0 to 1. true in the tick it holds again
func feel(share: float, lost: float) -> bool:
	found += share
	var from := _from
	var begun := 0.0
	for pat in PATS:
		var to := _hold.follow() + Vector2(pat.x * lost, 0.0)
		if found < pat.y:
			var u := smoothstep(begun, pat.y, found)
			position = from.lerp(to, u) + Vector2(0.0, DIP * lost * sin(PI * u) if begun > 0.0 else 0.0)
			return false
		from = to
		begun = pat.y
	holds = true
	position = _hold.point
	return true


func _underside(x: float, over: Vector2) -> TerrainProbe.Contact:
	var hit := _probe.cast(Vector2(x, over.y + BELOW), Vector2(x, over.y - ABOVE))
	return hit if hit != null and hit.normal.y > 0.5 else null
