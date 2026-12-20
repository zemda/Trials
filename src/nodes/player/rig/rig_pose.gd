extends RefCounted
## One tick of the figure in world space, enough to draw it. Two of them are blended between ticks.

enum { GRID, HEAD, CHEST, PELVIS, SHOULDER_NEAR, SHOULDER_FAR, HAND_NEAR, HAND_FAR, HIP_NEAR, HIP_FAR, FOOT_NEAR,
		FOOT_FAR, COUNT }

## One figure pixel in world px, the same pixel the tiles are drawn with.
const PIXEL := 1.0

var points := PackedVector2Array()
## Where the eyes look, in cells.
var eyes := Vector2.ZERO
var blink := false
var facing := 1.0
var hidden := false


func _init() -> void:
	points.resize(COUNT)


func copy_from(other: RefCounted) -> void:
	points = other.points.duplicate()
	eyes = other.eyes
	blink = other.blink
	facing = other.facing
	hidden = other.hidden


## Writes the blend of a and b at t into this pose. What is not a position switches at once, and a turn shows the
## new side straight away, since the grid mirrors and the old anchors mean nothing on it.
func blend(a: RefCounted, b: RefCounted, t: float) -> void:
	if a.facing != b.facing:
		copy_from(b)
		return
	for i in COUNT:
		points[i] = a.points[i].lerp(b.points[i], t)
	eyes = a.eyes.lerp(b.eyes, t)
	blink = b.blink
	facing = b.facing
	hidden = b.hidden
