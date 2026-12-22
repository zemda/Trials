class_name RamBody
extends RefCounted
## its parts, hung on its weights and its feet

## places of three, then pairs: look and jaw, sway and ear, turn of the rump and breath, turn of head and chest, the locks of its back
enum Weight { WITHERS, RUMP, HEAD, FACE, HAIR, LATE, TURN, WOOL }
enum Part {
	FAR_FORE, FAR_HIND = 3, TAIL = 6, RUMP, BARREL, WITHERS, LOCKS, SKIRT_HIND = 16, SKIRT_FORE, HIND, FORE = 21, NECK = 24, BEARD,
	HORN_FAR, JAW, SKULL, EAR, BLINKER, EYE,
}

const LEGS: PackedInt32Array = [Part.FAR_FORE, Part.FAR_HIND, Part.FORE, Part.HIND]
const HIPS: PackedVector2Array = [Vector2(2.0, 5.5), Vector2(1.5, 3.5), Vector2(-2.0, 5.5), Vector2(-2.5, 3.5)]
const FORE_BONES := Vector2(9.5, 9.5)
const HIND_BONES := Vector2(10.5, 10.0)
const HOOF := Vector2(0.0, -2.2)
## six locks of wool are its back, side by side from one end of what carries him to the other
const LOCKS: PackedFloat32Array = [-12.6, -7.6, -2.5, 2.5, 7.6, 12.6]
const LOCK_LONG := 16.0
## half of the last one with its round end
const END := 7.6
## where its rump and its chest stand, they push the back along when they are further off than SLACK
const STANDS := Vector2(-10.5, 8.0)
const SLACK := 2.5
## a dead one is a mound, so high over the middle of its body
const HEAP: PackedFloat32Array = [4.0, 8.0, 9.5, 9.0, 7.5, 3.5]
const NECK_LONG := 14.0
const BARREL_LONG := 18.5
## how much of its height the belly gains with a breath
const BREATH := 0.15

## its back is where he can stand on it, else it lies on the body
var carries := true
## 1 while he does, then the body moves under it and does not push it
var ridden := 0.0
## it sags when it is dead
var flat := 1.0
## no wool goes further than these
var walls := Vector2(-INF, INF)
## how far the head is thrown to one side
var wag := 0.0
## how far the head rolls on its horns
var roll := 0.0

var _figure: CreatureFigure


func _init(figure: CreatureFigure) -> void:
	_figure = figure


func dress(blinkers: bool, eye: bool) -> void:
	_figure.show_part(Part.BLINKER, blinkers)
	_figure.show_part(Part.EYE, eye)


func lay(base: Vector2, at: PackedVector2Array, feet: Array[GaitFoot]) -> void:
	var turn := at[Weight.TURN]
	var hind := at[Weight.LATE].x
	var side := 1.0 if turn.y >= 0.0 else -1.0
	var back := 1.0 if hind >= 0.0 else -1.0
	var breath := at[Weight.LATE].y
	var withers := base + at[Weight.WITHERS] + Vector2(0.4 * breath * side, 0.0)
	var rump := base + at[Weight.RUMP] - Vector2(0.9 * breath * back, 0.0)
	# legs that lie on the ground bend up
	var knees := 0.0 if carries else -1.0
	for i in 4:
		var fore := i % 2 == 0
		var way := side if fore else back
		var foot := feet[i]
		var hip := HIPS[i]
		hip = withers + Vector2(hip.x * turn.y, hip.y) if fore else rump + Vector2(hip.x * hind, hip.y)
		var toe := foot.hold.normal.x if foot.stands else way * lerpf(0.8, -0.3, foot.progress)
		_figure.leg(LEGS[i], hip, foot.position + HOOF, FORE_BONES if fore else HIND_BONES, Vector2(way if fore else -way, knees), Transform2D(toe, Vector2(way, 1.0), 0.0, Vector2.ZERO))
	var along := withers - rump
	var middle := rump + along * 0.5 + Vector2(0.0, 1.6)
	if along.x < 0.0:
		along = -along
	var sway := clampf(at[Weight.HAIR].x, -0.9, 0.9)
	_figure.place(Part.TAIL, rump + Vector2(-9.0 * hind, -7.0), sway * 0.5, Vector2(back, 1.0))
	_figure.place(Part.RUMP, rump, 0.0, Vector2(back, flat))
	_figure.place(Part.BARREL, middle, along.angle(), Vector2(side * clampf(along.x / BARREL_LONG, 0.55, 1.3), flat + BREATH * breath))
	_figure.place(Part.WITHERS, withers, 0.0, Vector2(side, flat))
	_lay_back(base, rump, withers, at, side)
	_hang(Part.SKIRT_HIND, rump + Vector2(1.5 * back, 5.5 + breath), sway, back, 8.0, base.y)
	_hang(Part.SKIRT_FORE, withers + Vector2(-1.5 * side, 6.5 + breath), sway, side, 8.0, base.y)
	_lay_head(base, withers, at, sway)


## its top is where the game carries him, whatever the body does under it
func _lay_back(base: Vector2, rump: Vector2, withers: Vector2, at: PackedVector2Array, side: float) -> void:
	var left := rump if rump.x < withers.x else withers
	var right := withers if rump.x < withers.x else rump
	var from := _pushed(left.x - base.x - (STANDS.x if side > 0.0 else -STANDS.y))
	var to := _pushed(right.x - base.x - (STANDS.y if side > 0.0 else -STANDS.x))
	for i in LOCKS.size():
		var x := clampf(base.x + LOCKS[i] + lerpf(from, to, i * 0.2), walls.x + END, walls.y - END)
		var share := clampf((x - left.x) / maxf(right.x - left.x, 1.0), 0.0, 1.0)
		var root := Vector2(clampf(x, left.x - 6.0, right.x + 6.0), lerpf(left.y, right.y, share) - 5.0)
		var stands := maxf(at[Weight.WOOL + (i >> 1)][i & 1], 0.0)
		var top := Vector2(x, base.y - Ram.BACK_HEIGHT - stands) if carries else Vector2(root.x, root.y - HEAP[i] * flat - stands)
		_figure.lay(Part.LOCKS + i, Transform2D(Vector2.RIGHT if i > 0 else Vector2.LEFT, (root - top) / LOCK_LONG, top))


func _pushed(off: float) -> float:
	return signf(off) * maxf(absf(off) - SLACK, 0.0) * (1.0 - ridden)


func _lay_head(base: Vector2, withers: Vector2, at: PackedVector2Array, sway: float) -> void:
	var head := base + at[Weight.HEAD]
	var turn := at[Weight.TURN].x
	var face := 1.0 if turn >= 0.0 else -1.0
	_figure.span(Part.NECK, withers + Vector2(0.0, 1.0), head + Vector2(-2.0 * face, 1.0), NECK_LONG)
	_hang(Part.BEARD, withers.lerp(head, 0.35) + Vector2(0.0, 5.0), sway, face, 7.0, base.y)
	head.x += roll * 7.0
	var skull := Transform2D(at[Weight.FACE].x * face + roll, Vector2(face * maxf(absf(turn), 0.5) * (1.0 - 0.2 * absf(wag)), 1.0), 0.0, head)
	_figure.lay(Part.HORN_FAR, skull)
	_figure.lay(Part.SKULL, skull)
	_figure.lay(Part.JAW, skull * Transform2D(at[Weight.FACE].y, Vector2(1.2, 3.6)))
	_figure.lay(Part.EAR, skull * Transform2D(at[Weight.HAIR].y, Vector2(0.4, 1.0)))
	_figure.lay(Part.BLINKER, skull)
	_figure.lay(Part.EYE, skull.translated_local(Vector2(6.0, -1.2)))


## hair that hangs from a place, as long as there is room above the ground
func _hang(part: int, from: Vector2, sway: float, way: float, long: float, ground: float) -> void:
	_figure.place(part, from, sway, Vector2(way, clampf((ground - from.y) / long, 0.2, 1.0)))
