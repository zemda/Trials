class_name AssassinBody
extends RefCounted
## its parts, hung on its weights and its feet, or on its bones once it is dead

## places of four, then pairs: side its head and its body turn to, bend of its head and its breath, where its eyes look,
## both rags, near hand on the heart
enum Weight { HIPS, CHEST, HEAD, HEART, TURN, NOD, EYES, RAGS, HANDS }
enum Part {
	SHARD, FAR_ARM = 10, FAR_LEG = 12, RAG = 15, LEG = 17, HEM = 20, TRUNK, HEAD, EYES, FAR_HAND, HEART, ARM, HAND = 28,
	EYES_LOW, EYES_WIDE, EYES_SHUT, HEART_SWOLLEN, FLASH = 35, TRUNK_LIES, HAND_OPEN, HEAD_LIES, LOW_LIES,
}

const PLACES: PackedInt32Array = [Weight.HIPS, Weight.CHEST, Weight.HEAD, Weight.HEART]
const TRUNK := 5.2
const LEG := 4.4
const ARM := 5.0
const ANKLE := Vector2(0.0, -1.0)
const ELBOW := -0.9
## from the middle of the heart
const FAR_HAND := Vector2(3.8, 2.0)
const FACE := Vector2(1.7, 0.4)
## its face when it lies on its cheek, and its eyes there are so many pictures further
const CHEEK := Vector2(-1.0, 0.0)
const LYING := Part.LOW_LIES - Part.EYES_LOW
const NECK := 6.4
## its shirt ends that high over the floor (px), and is so flat when it lies
const HEM := 3.0
const FLAT := 0.55
const TOES := 1.1
const QUARTER := PI * 0.5

var hips := Vector2.ZERO
var chest := Vector2.ZERO
var head := Vector2.ZERO
var heart := Vector2.ZERO
var hand := Vector2.ZERO
var far_hand := Vector2.ZERO
## near one first
var feet: PackedVector2Array = [Vector2.ZERO, Vector2.ZERO]
var turn := Vector2.ONE
var nod := 0.0
var eyes := Vector2.ZERO
var rags := Vector2.ZERO
var ground := INF
var knees := Vector2.RIGHT
var limp := false:
	set(is_limp):
		limp = is_limp
		_figure.wear(Part.TRUNK, Part.TRUNK_LIES if limp else Part.TRUNK)
		_figure.wear(Part.HAND, Part.HAND_OPEN if limp else Part.HAND)
		_figure.wear(Part.FAR_HAND, Part.HAND_OPEN if limp else Part.FAR_HAND)
		if limp:
			ground = INF
			_planted.fill(0)
		else:
			crown = 0.0
## the way its crown points once it lies on its cheek
var crown := 0.0:
	set(way):
		if way != crown:
			crown = way
			_figure.wear(Part.HEAD, Part.HEAD if way == 0.0 else Part.HEAD_LIES)

var _figure: CreatureFigure
var _planted: PackedByteArray = [1, 1]


func _init(figure: CreatureFigure) -> void:
	_figure = figure


func take(base: Vector2, at: PackedVector2Array, legs: LegSet) -> void:
	hips = base + at[Weight.HIPS]
	chest = base + at[Weight.CHEST]
	head = base + at[Weight.HEAD]
	heart = base + at[Weight.HEART]
	turn = at[Weight.TURN]
	nod = at[Weight.NOD].x * turn.x
	eyes = at[Weight.EYES]
	rags = at[Weight.RAGS]
	knees = Vector2(signf(turn.y), 0.0)
	hand = _in_reach(heart + at[Weight.HANDS] * Vector2(turn.y, 1.0))
	far_hand = _in_reach(heart + FAR_HAND * Vector2(turn.y, 1.0))
	ground = base.y
	for i in 2:
		feet[i] = legs.feet[i].position
		_planted[i] = int(legs.feet[i].stands)


func shoulder() -> Vector2:
	return chest + Vector2(0.6 * turn.y, -0.6)


func lay() -> void:
	var side := 1.0 if turn.y >= 0.0 else -1.0
	var way := Vector2(side, 1.0)
	var lean := (chest - hips).angle() + QUARTER
	var cloth := Vector2(side * lerpf(1.0, FLAT, absf(sin(lean))), 1.0)
	_leg(Part.LEG, hips + Vector2(0.8 * side, 0.4), 0, way)
	_leg(Part.FAR_LEG, hips + Vector2(-0.8 * side, 0.2), 1, way)
	_figure.span(Part.TRUNK, hips, chest, TRUNK)
	_figure.place(Part.HEM, Vector2(hips.x, minf(hips.y, ground - HEM)), lean if limp else lean * 0.5, cloth)
	_figure.place(Part.RAG, hips + Vector2(-1.8 * side, 0.6), rags.x, cloth if limp else way)
	_figure.place(Part.RAG + 1, hips + Vector2(1.6 * side, 1.0), rags.y, cloth if limp else way)
	_face()
	_arm(Part.ARM, Part.HAND, shoulder(), hand, side)
	_arm(Part.FAR_ARM, Part.FAR_HAND, chest + Vector2(1.4 * turn.y, -0.4), far_hand, side)
	_figure.place(Part.HEART, heart)


## only its head turns freely, its eyes would lose their shape
func _face() -> void:
	if crown != 0.0:
		var lies := Vector2(crown, 1.0)
		_figure.place(Part.HEAD, head, nod, lies)
		_figure.place(Part.EYES, head + (CHEEK * lies).rotated(nod), 0.0, lies)
		return
	_figure.place(Part.HEAD, head, nod)
	_figure.place(Part.EYES, head + (Vector2(FACE.x * turn.x, FACE.y) + eyes).rotated(nod), roundf(nod / QUARTER) * QUARTER if limp else 0.0)


func _in_reach(at: Vector2) -> Vector2:
	var from := shoulder()
	return from + (at - from).limit_length(ARM * 2.0)


func _leg(first: int, hip: Vector2, which: int, way: Vector2) -> void:
	var ankle := hip + (feet[which] + ANKLE - hip).limit_length(LEG * 2.0 - 0.1)
	var knee := TwoBone.joint(hip, ankle, LEG, LEG, knees)
	_figure.span(first, hip, knee, LEG)
	_figure.span(first + 1, knee, ankle, LEG)
	var toes := 0.0 if _planted[which] == 1 else angle_difference(QUARTER, (ankle - knee).angle())
	if not limp:
		toes = clampf(toes, -TOES, TOES)
	_figure.place(first + 2, ankle, toes, way)


func _arm(first: int, last: int, from: Vector2, to: Vector2, side: float) -> void:
	var elbow := TwoBone.bow(from, to, ARM * 2.0, ELBOW * side)
	_figure.span(first, from, elbow, ARM)
	_figure.span(first + 1, elbow, to, ARM)
	_figure.place(last, to, (to - elbow).angle() if limp else 0.0)
