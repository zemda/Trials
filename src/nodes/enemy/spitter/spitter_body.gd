class_name SpitterBody
extends RefCounted
## its parts, hung on its weights, its neck and its feet

## places of the body, the four joints of the neck and the belly, then pairs: look and gape, turn of head and body,
## how far the chest is down and the wing up, how full the belly is and how flat it is pressed, how far the stones in it have slid
enum Weight { BODY, BELLY, LOW, MID, HIGH, HEAD, FACE, TURN, LEAN, GUT, STONES }
enum Part { FAR_LEG, LEG = 3, TAIL = 6, BELLY, STONE, SPLINTER, TRUNK, WING, NECK, LUMP = 16, RUFF, CORE, JAW, SKULL }

const CHEST := Vector2(5.0, -3.4)
const HIP := Vector2(0.2, 3.6)
const HIPS_APART := 1.6
const LEG := Vector2(6.2, 7.6)
const ANKLE := Vector2(0.0, -2.0)
const TAIL := Vector2(-6.4, -1.4)
const WING := Vector2(1.0, -3.0)
## where the jaw hangs on the skull
const HINGE := Vector2(-0.6, 1.4)
## how much of a gape the upper beak does
const CROWN := 0.34
## the belly when nothing is left in it, share of its size
const SLACK := 0.6
## the least and the most it hangs from the body, and how it drags that with it (px, 1/s)
const HANGS: PackedVector2Array = [Vector2(-5.0, 0.6), Vector2(5.0, 6.8)]
const DRAGS := 14.0
## from its middle to its lowest point, and how flat the ground can press it
const SAGS := 8.6
const FLAT := 0.42
const STONES: PackedVector2Array = [Vector2(5.8, 3.4), Vector2(-4.4, 5.2)]
## how full the belly is when each of them is in there
const STONES_FROM: PackedFloat32Array = [0.42, 0.74]
const SLIDES := 2.4

var body := Vector2.ZERO
var belly := Vector2.ZERO
var chest := Vector2.ZERO
## y of the ground it stands on
var ground := INF

var _figure: CreatureFigure


func _init(figure: CreatureFigure) -> void:
	_figure = figure


func hang(weights: Weights) -> void:
	var off := weights.at[Weight.BELLY] - weights.at[Weight.BODY]
	var held := off.clamp(HANGS[0], HANGS[1])
	if held != off:
		weights.at[Weight.BELLY] = weights.at[Weight.BODY] + held
		weights.rate[Weight.BODY] += (off - held) * DRAGS


func take(seat: Vector2, at: PackedVector2Array) -> void:
	body = seat + at[Weight.BODY]
	belly = seat + at[Weight.BELLY]
	chest = _on_body(CHEST, at[Weight.LEAN].x, at[Weight.TURN].y)


func lay(at: PackedVector2Array, tail: float, neck: SpitterNeck, feet: Array[GaitFoot]) -> void:
	var turn := at[Weight.TURN]
	var lean := at[Weight.LEAN].x
	var side := 1.0 if turn.y >= 0.0 else -1.0
	var way := Vector2(side, 1.0)
	_leg(Part.LEG, 1.0, turn.y, lean, feet[0].position)
	_leg(Part.FAR_LEG, -1.0, turn.y, lean, feet[1].position)
	_figure.place(Part.TRUNK, body, lean * side, way)
	_figure.place(Part.TAIL, _on_body(TAIL, lean, turn.y), (lean + tail) * side, way)
	_figure.place(Part.WING, _on_body(WING, lean, turn.y), (lean + at[Weight.LEAN].y) * side, way)
	_lay_belly(at[Weight.GUT], at[Weight.STONES], turn.y, side)
	var joints := neck.joints
	for i in SpitterNeck.LINKS:
		_figure.place(Part.NECK + i, joints[i], (joints[i + 1] - joints[i]).angle(), Vector2(1.0, side))
	_figure.place(Part.RUFF, chest, (joints[1] - joints[0]).angle(), Vector2(1.0, side))
	_lay_skull(joints[SpitterNeck.LINKS], at[Weight.FACE], turn.x)


func lay_lump(place: Vector2) -> void:
	_figure.place(Part.LUMP, place)
	_figure.place(Part.CORE, place)


func _lay_belly(gut: Vector2, slid: Vector2, turned: float, side: float) -> void:
	var fat := lerpf(SLACK, 1.0, gut.x)
	var flat := clampf(1.0 - (ground - belly.y) / (SAGS * fat), gut.y, maxf(gut.y, FLAT))
	belly.y = minf(belly.y, ground - SAGS * fat * (1.0 - flat))
	_figure.place(Part.BELLY, belly, 0.0, Vector2(side * fat * (1.0 + flat), fat * (1.0 - flat)))
	for i in STONES.size():
		var seat := Vector2(STONES[i].x * turned, STONES[i].y) * Vector2(1.0 + flat, 1.0 - flat) * fat + slid.limit_length(SLIDES)
		var size := clampf((gut.x - STONES_FROM[i]) * 5.0, 0.0, 1.0)
		_figure.place(Part.STONE + i, belly + seat, 0.0, Vector2(side * size, size))


func _lay_skull(place: Vector2, face: Vector2, turned: float) -> void:
	var side := 1.0 if turned >= 0.0 else -1.0
	var narrow := Vector2(side * maxf(absf(turned), 0.45), 1.0)
	var up := (face.x - face.y * CROWN) * side
	_figure.place(Part.SKULL, place, up, narrow)
	_figure.place(Part.JAW, place + (HINGE * narrow).rotated(up), (face.x + face.y * (1.0 - CROWN)) * side, narrow)


func _on_body(seat: Vector2, lean: float, turned: float) -> Vector2:
	var out := seat.rotated(lean)
	return body + Vector2(out.x * turned, out.y)


## its knees point backwards
func _leg(first: int, near: float, turned: float, lean: float, foot: Vector2) -> void:
	var hip := _on_body(HIP, lean, turned) + Vector2(HIPS_APART * near * turned, 0.0)
	var ankle := hip + (foot + ANKLE - hip).limit_length(LEG.x + LEG.y - 0.1)
	var way := 1.0 if turned >= 0.0 else -1.0
	var knee := TwoBone.joint(hip, ankle, LEG.x, LEG.y, Vector2(-way, -0.5))
	knee.x = lerpf((hip.x + ankle.x) * 0.5, knee.x, absf(turned))
	_figure.span(first, hip, knee, LEG.x)
	_figure.span(first + 1, knee, ankle, LEG.y)
	_figure.place(first + 2, ankle, 0.0, Vector2(way, 1.0))
