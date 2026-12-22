class_name Links
extends RefCounted
## points in a row that hang on the first, none further from the one before than a link: a rope, a tail, a neck that fell

const WEIGHT := 900.0
## share of what a link was pulled back that slows the one it hangs on, without it a rope whips itself up
const HEAVY := 0.8
## how far it may be under the shelf and still lie on it (px)
const SHELF_DEEP := 5.0
## a link pulled this many times its length comes loose from what it is caught on
const TEARS := 1.6
const OFF_GROUND := 0.5
## a slide shorter than this holds (px)
const GRIPS := 0.3
## it feels the floor this much earlier, so what lies there does not fall and rise again
const SKIN := Vector2(0.0, 0.6)
## moved less than this it is still (px²), after so many ticks it is not stepped until its root moves further than slack
const STILL := 0.015
const CALM := 12
const SLACK := 1.0
## a pull that changed less is the same (px/s²)
const EASES := 10.0

var at := PackedVector2Array()
## share of its speed a point keeps in a tick in the air, and along the ground
var keep := 0.95
var slides := 0.75
## what else pulls at all of them (px/s²)
var pull := Vector2.ZERO
## a line from left to right that carries them from above, the back it hangs on
var shelf := PackedVector2Array()

var _was := PackedVector2Array()
var _long := 0.0
var _probe: TerrainProbe
var _calm := 0
var _pulled := Vector2.ZERO


func _init(count: int, long: float, probe: TerrainProbe) -> void:
	_long = long
	_probe = probe
	at.resize(count + 1)
	_was.resize(count + 1)


## put down along a line, as far as there is room, on what is no deeper below than falls
func lay(root: Vector2, along: Vector2, falls: float) -> void:
	_calm = 0
	at[0] = root
	for i in range(1, at.size()):
		var to := at[i - 1] + along * _long
		at[i] = to if _probe.cast(at[i - 1], to) == null else at[i - 1]
	for i in range(1, at.size()):
		var down := at[i] + Vector2(0.0, falls)
		var top := _shelf_under(at[i], down)
		if top < down.y:
			at[i].y = top
			continue
		var floors := _probe.cast(at[i], down)
		if floors != null:
			at[i].y = floors.point.y - OFF_GROUND
	_was = at.duplicate()


## the further from its root the more
func throw(speed: Vector2, delta: float) -> void:
	_calm = 0
	for i in at.size():
		_was[i] -= speed * delta * (float(i) / at.size())


func hush() -> void:
	_was = at.duplicate()


## false if it lay still and nothing has changed
func step(root: Vector2, delta: float) -> bool:
	if pull.distance_squared_to(_pulled) > EASES * EASES:
		_pulled = pull
		_calm = 0
	if _calm > CALM and root.distance_squared_to(at[0]) < SLACK:
		return false
	var force := (pull + Vector2(0.0, WEIGHT)) * delta * delta
	var most := root.distance_squared_to(at[0])
	at[0] = root
	var before := root
	for i in range(1, at.size()):
		var here := at[i]
		var falls := here + (here - _was[i]) * keep + force
		var to := falls
		var off := falls - before
		var far := off.length()
		if far > _long:
			to = before + off * (_long / far)
			_was[i - 1] += (to - falls) * HEAVY
		_was[i] = here
		var top := _shelf_under(here, to)
		if to.y > top:
			to.y = top
			_was[i].y = top
		else:
			var hit := _probe.cast(here, to + SKIN)
			if hit != null:
				to = _slide(i, to, hit, before)
		most = maxf(most, here.distance_squared_to(to))
		at[i] = to
		before = to
	_calm = _calm + 1 if most < STILL else 0
	return true


func _slide(i: int, to: Vector2, hit: TerrainProbe.Contact, before: Vector2) -> Vector2:
	var into := to - hit.point
	var along := (into - hit.normal * into.dot(hit.normal)) * slides
	var held := hit.point + hit.normal * OFF_GROUND
	if along.length_squared() < GRIPS * GRIPS or _probe.cast(held, held + along) != null:
		along = Vector2.ZERO
	held += along
	if held.distance_squared_to(before) > _long * _long * TEARS * TEARS:
		held = _come_loose(before, to)
	_was[i] = held - along
	return held


## it goes on where the one before it can see it
func _come_loose(before: Vector2, to: Vector2) -> Vector2:
	var hit := _probe.cast(before, to)
	return to if hit == null else hit.point + hit.normal * OFF_GROUND


func _shelf_under(here: Vector2, to: Vector2) -> float:
	if shelf.is_empty() or to.x < shelf[0].x or to.x > shelf[-1].x:
		return INF
	for i in range(1, shelf.size()):
		if to.x <= shelf[i].x:
			var from := shelf[i - 1]
			var top := lerpf(from.y, shelf[i].y, (to.x - from.x) / maxf(shelf[i].x - from.x, 0.01))
			return top if here.y < top + SHELF_DEEP else INF
	return INF
