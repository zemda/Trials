class_name HoundBody
extends RefCounted
## its parts, hung on its weights, its feet and its rope

## places of three, then pairs: look and jaw, ears and hackles, arch of the back and tail, turn of head and chest, turn of the hips and breath, pull at the rope
enum Weight { CHEST, HIPS, HEAD, FACE, EARS, BACK, TURN, LATE, ROPE }
enum Part { FAR_FORE, FAR_HIND = 3, TAIL = 6, HACKLES, HIPS, WAIST, RIBS, CHEST, HIND, FORE = 15, NECK = 18, STRAP, FRAY, ROPE, EAR_FAR = 28, JAW, SKULL, EAR, EYE }

const LEGS: PackedInt32Array = [Part.FAR_FORE, Part.FAR_HIND, Part.FORE, Part.HIND]
const JOINTS: PackedVector2Array = [Vector2(2.0, 2.4), Vector2(0.6, 1.4), Vector2(-0.4, 2.6), Vector2(-1.2, 1.6)]
const PAW := Vector2(0.0, -1.7)
const HEEL := 4.6
## a leg stretched far ahead bends up, and any leg whose joint is less than folds over its foot, else the knee goes through the floor
const KNEE := -0.5
const FOLDED := -2.0
const FOLDS := 3.6
const LINKS := 7
const LINK := 7.0
const HALF_BACK := 7.5
const NECK_LONG := 9.0
## where the rope is tied
const KNOT := Vector2(-1.6, -6.6)
const BREATH := 0.14

var rope: Links

var _figure: CreatureFigure
var _sheet: HoundSheet


func _init(figure: CreatureFigure, sheet: HoundSheet, probe: TerrainProbe) -> void:
	_figure = figure
	_sheet = sheet
	rope = Links.new(LINKS, LINK, probe)
	rope.shelf.resize(3)


func dress(kills: bool) -> void:
	_figure.show_part(Part.EYE, kills)


func knot(seat: Vector2, at: PackedVector2Array) -> Vector2:
	return seat + at[Weight.CHEST] + Vector2(KNOT.x * at[Weight.TURN].y, KNOT.y)


func loin(at: PackedVector2Array) -> Vector2:
	var half := (at[Weight.CHEST] - at[Weight.HIPS]) * 0.5
	var bent := sqrt(maxf(HALF_BACK * HALF_BACK * _sheet.size.x * _sheet.size.x - half.length_squared(), 0.0))
	return at[Weight.HIPS] + half - Vector2(0.0, bent * at[Weight.BACK].x)


## its back carries the rope
func lift_rope(seat: Vector2, at: PackedVector2Array) -> void:
	var hips := seat + at[Weight.HIPS] + Vector2(-4.0 * at[Weight.LATE].x, -4.4)
	var chest := seat + at[Weight.CHEST] + Vector2(0.0, -6.4)
	var first := hips.x < chest.x
	rope.shelf[0] = hips if first else chest
	rope.shelf[1] = seat + loin(at) + Vector2(0.0, -4.0)
	rope.shelf[2] = chest if first else hips


func lay(seat: Vector2, at: PackedVector2Array, feet: Array[GaitFoot]) -> void:
	var turn := at[Weight.TURN]
	var hind := at[Weight.LATE].x
	var side := 1.0 if turn.y >= 0.0 else -1.0
	var back := 1.0 if hind >= 0.0 else -1.0
	var breath := 1.0 + BREATH * at[Weight.LATE].y
	var chest := seat + at[Weight.CHEST]
	var hips := seat + at[Weight.HIPS]
	var middle := seat + loin(at)
	for i in 4:
		_lay_leg(i, chest if i % 2 == 0 else hips, turn.y if i % 2 == 0 else hind, feet[i])
	_figure.place(Part.TAIL, hips + Vector2(-3.8 * hind, -2.2), at[Weight.BACK].y * back, Vector2(back, 1.0))
	_figure.place(Part.HIPS, hips, 0.0, Vector2(back, 1.0))
	_figure.span(Part.WAIST, hips, middle, HALF_BACK)
	_figure.span(Part.RIBS, middle, chest, HALF_BACK)
	_figure.place(Part.CHEST, chest, 0.0, Vector2(side, breath))
	var along := chest - middle
	_figure.place(Part.HACKLES, middle + Vector2(0.0, -2.6), along.angle() if side > 0.0 else (-along).angle(), Vector2(side, maxf(at[Weight.EARS].y, 0.05)))
	_figure.place(Part.STRAP, chest, 0.0, Vector2(side, breath))
	_lay_head(seat + at[Weight.HEAD], chest, at)


func _lay_leg(i: int, mass: Vector2, turned: float, foot: GaitFoot) -> void:
	var way := 1.0 if turned >= 0.0 else -1.0
	var joint := mass + Vector2(JOINTS[i].x * turned, JOINTS[i].y)
	var toe := foot.position + PAW
	var knee := KNEE if toe.y - joint.y > FOLDS else FOLDED
	if i % 2 == 0:
		var lifts := 0.0 if foot.stands else way * lerpf(0.9, -0.3, foot.progress)
		_figure.leg(LEGS[i], joint, toe, _sheet.fore_bones, Vector2(-way, knee), Transform2D(lifts, Vector2(way, 1.0), 0.0, Vector2.ZERO))
		return
	var lean := clampf(0.4 + (foot.position.x - joint.x) * way * 0.075, -0.5, 1.25)
	if not foot.stands:
		lean = minf(lean + 0.5, 1.4)
	var down := Vector2(sin(lean) * way, cos(lean))
	_figure.leg(LEGS[i], joint, toe - down * HEEL, _sheet.hind_bones, Vector2(way, knee), Transform2D(down, Vector2(-down.y, down.x) * way, Vector2.ZERO))


func _lay_head(head: Vector2, chest: Vector2, at: PackedVector2Array) -> void:
	var turn := at[Weight.TURN].x
	var face := 1.0 if turn >= 0.0 else -1.0
	_figure.span(Part.NECK, chest + Vector2(1.0 * face, -1.6), head + Vector2(1.2 * face, 0.6), NECK_LONG)
	var skull := Transform2D(at[Weight.FACE].x * face, Vector2(face * maxf(absf(turn), 0.5), 1.0), 0.0, head)
	_figure.lay(Part.SKULL, skull)
	_figure.lay(Part.JAW, skull * Transform2D(at[Weight.FACE].y, Vector2(1.4, 2.8)))
	_figure.lay(Part.EAR_FAR, skull * Transform2D(at[Weight.EARS].x * 0.8 + 0.1, Vector2(2.4, -3.0)))
	_figure.lay(Part.EAR, skull * Transform2D(at[Weight.EARS].x, Vector2(0.6, -2.4)))
	_figure.lay(Part.EYE, skull.translated_local(Vector2(3.0, -1.0)))


func lay_rope() -> void:
	for i in LINKS:
		_figure.span(Part.ROPE + LINKS - 1 - i, rope.at[i], rope.at[i + 1], LINK)
	var end := rope.at[LINKS]
	var along := end - rope.at[LINKS - 1]
	_figure.place(Part.FRAY, end, along.angle(), Vector2(1.0, 1.0 if along.x >= 0.0 else -1.0))
