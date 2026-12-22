class_name QuillerBolts
extends RefCounted
## the bolts that hit it once, still in its back

const Part := QuillerBody.Part
const COUNT := 5
const LONG := 16.0
## the one its hand reaches
const PULLED := 3
## where their points sit, seen from its chest, and where the other ends stick out to
const SEATS: PackedVector2Array = [Vector2(-1.4, -2.4), Vector2(-2.2, -0.6), Vector2(-2.2, 1.8), Vector2(0.8, -2.2), Vector2(-1.8, 4.2)]
const TURNS: PackedFloat32Array = [4.0, 3.58, 3.18, 4.45, 2.84]
## how much deeper one sits that has only begun to come out
const DEEP := 11.0
const ENDLESS := Vector2(-INF, INF)

## how far the next one has come out, 1 all of it
var grown := 1.0
## how far the hand has pulled it (px)
var pulled := 0.0
var in_hand := false
## x from and to where there is floor under their ends
var floor_ends := ENDLESS
## of the one the hand pulls: its point, and where it points to
var point := Vector2.ZERO
var way := Vector2.RIGHT
## the rock above it, y
var roof := -INF

var _figure: CreatureFigure


func _init(figure: CreatureFigure) -> void:
	_figure = figure


## a bolt under a low ceiling lies down
func feel(probe: TerrainProbe, stand: Vector2) -> void:
	var above := probe.cast(stand + Vector2(0.0, -18.0), stand + Vector2(0.0, -46.0))
	roof = above.point.y + 2.0 if above != null else -INF


func lay(body: QuillerBody, at: PackedVector2Array, ground: float) -> void:
	var turned := at[QuillerBody.Weight.TURN].y
	var a := at[QuillerBody.Weight.BOLTS]
	var b := at[QuillerBody.Weight.MORE_BOLTS]
	for i in COUNT:
		var shake := a[i] if i < 2 else b[i - 2] if i < 4 else -0.6 * (a.y + b.x)
		var out := Vector2.from_angle(TURNS[i] + shake)
		var seat := SEATS[i]
		out = Vector2(out.x * turned, out.y).rotated(body.lean)
		seat = body.chest + Vector2(seat.x * turned, seat.y).rotated(body.lean)
		if i == PULLED:
			seat += out * (pulled - DEEP * (1.0 - grown))
		var end := seat + out * LONG
		if end.y < roof:
			out = _under(seat, out)
			end = seat + out * LONG
		elif end.y > ground and end.x > floor_ends.x and end.x < floor_ends.y:
			seat -= out * (end.y - ground) / maxf(out.y, 0.3)
			end = seat + out * LONG
		if i == PULLED:
			point = seat
			way = -out
			_figure.show_part(Part.BOLT + i, not in_hand)
		_figure.span(Part.BOLT + i, seat, end, LONG)


func _under(seat: Vector2, out: Vector2) -> Vector2:
	var up := clampf((seat.y - roof) / LONG, 0.0, 1.0)
	return Vector2(signf(out.x) * sqrt(1.0 - up * up), -up)
