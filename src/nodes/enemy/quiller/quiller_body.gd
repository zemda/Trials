class_name QuillerBody
extends RefCounted
## its parts, hung on its weights and its feet

## places of three, then pairs: look, turn of head and chest, rags, places of the free hand and the bow, turn and bend of the bow,
## how far the bolts in its back are turned, turn of the board and how high it is lifted
enum Weight { HIPS, CHEST, HEAD, FACE, TURN, RAGS, HAND, BOW, STRING, BOLTS, MORE_BOLTS, BOARD }
enum Part {
	FAR_LEG, FAR_FOOT = 2, BOLT, FATAL = 8, FAR_ARM, LEG = 11, FOOT = 13, TRUNK, RAG, HIPS = 17, HUNCH, COWL, ARM,
	STRING = 22, FACE, LIMB, LOW_STRING = 26, BOARD, FIST, HELD, POINT, HAND,
}

## those that are places
const PLACES: PackedInt32Array = [Weight.HIPS, Weight.CHEST, Weight.HEAD, Weight.HAND, Weight.BOW]
const LEG := Vector2(6.6, 6.4)
const ANKLE := Vector2(0.0, -1.4)
const ARM := 7.2
const TRUNK := 7.5
const COWL := 5.0
## elbows hang down in front, point back when it draws and up when it reaches over its shoulder
const ELBOW := -0.95
const BOARD := 13.0
## the board stands that far before it, and hangs from its arm where there is no floor
const BEFORE := 10.4
const HANGS := 3.0

var hips := Vector2.ZERO
var chest := Vector2.ZERO
var head := Vector2.ZERO
## 1 or -1
var side := 1.0
## how far its back is bent from upright
var lean := 0.0

var _figure: CreatureFigure
var _base := Vector2.ZERO
## how far the board hangs below its feet, on its left and on its right
var _hangs := Vector2.ZERO


func _init(figure: CreatureFigure) -> void:
	_figure = figure


func feel(probe: TerrainProbe, stand: Vector2) -> void:
	for i in 2:
		var x := stand.x + BEFORE * (2 * i - 1)
		_hangs[i] = HANGS if probe.cast(Vector2(x, stand.y - 4.0), Vector2(x, stand.y + 4.0)) == null else 0.0


func take(base: Vector2, at: PackedVector2Array) -> void:
	_base = base
	hips = base + at[Weight.HIPS]
	chest = base + at[Weight.CHEST]
	head = base + at[Weight.HEAD]
	side = 1.0 if at[Weight.TURN].y >= 0.0 else -1.0
	lean = (chest - hips).angle() + PI * 0.5


func shoulder(turned: float) -> Vector2:
	return chest + Vector2(1.0 * turned, -2.6).rotated(lean)


func lay(at: PackedVector2Array, feet: Array[GaitFoot], hand: Vector2, fist: Vector2, ground: float) -> void:
	var turn := at[Weight.TURN]
	_leg(Part.LEG, hips + Vector2(turn.y, 0.5), feet[0].position, turn.y)
	_leg(Part.FAR_LEG, hips + Vector2(-turn.y, 0.0), feet[1].position, turn.y)
	var way := Vector2(side, 1.0)
	_figure.span(Part.TRUNK, hips, chest, TRUNK)
	_figure.place(Part.HIPS, hips, lean * 0.5, way)
	_figure.place(Part.HUNCH, chest, lean, way)
	var face := 1.0 if turn.x >= 0.0 else -1.0
	_figure.span(Part.COWL, chest + Vector2(0.5 * turn.y, -2.4).rotated(lean), head + Vector2(-1.2 * face, 0.4), COWL)
	_figure.place(Part.FACE, head, at[Weight.FACE].x * face, Vector2(face * maxf(absf(turn.x), 0.45), 1.0))
	for i in 2:
		_figure.place(Part.RAG + i, hips + Vector2((2.2 - 4.4 * i) * side, 2.0), at[Weight.RAGS].x * (1.0 - 0.3 * i), way)
	_arm(Part.ARM, shoulder(turn.y), hand)
	_figure.place(Part.HAND, hand)
	_arm(Part.FAR_ARM, chest + Vector2(2.0 * turn.y, -1.0).rotated(lean), fist)
	_figure.place(Part.FIST, fist)
	var board := at[Weight.BOARD]
	var low := _hangs[0 if side < 0.0 else 1] * absf(turn.y) - maxf(board.y, 0.0)
	_figure.place(Part.BOARD, Vector2(_base.x + BEFORE * turn.y, ground - BOARD * cos(board.x) + low), -board.x, way)


func _leg(first: int, hip: Vector2, foot: Vector2, turned: float) -> void:
	# a foot in the air goes no further than its leg
	var ankle := hip + (foot + ANKLE - hip).limit_length(LEG.x + LEG.y - 0.1)
	var way := 1.0 if turned >= 0.0 else -1.0
	var knee := TwoBone.joint(hip, ankle, LEG.x, LEG.y, Vector2(way, 0.0))
	knee.x = lerpf((hip.x + ankle.x) * 0.5, knee.x, absf(turned))
	_figure.span(first, hip, knee, LEG.x)
	_figure.span(first + 1, knee, ankle, LEG.y)
	_figure.place(first + 2, ankle, 0.0, Vector2(way, 1.0))


func _arm(first: int, from: Vector2, to: Vector2) -> void:
	var elbow := TwoBone.bow(from, to, ARM * 2.0, ELBOW * side)
	_figure.span(first, from, elbow, ARM)
	_figure.span(first + 1, elbow, to, ARM)

