extends RefCounted
## One tick of the figure in world space, enough to draw it. Two of them are blended between ticks.

const LegStyle := preload("res://core/rig/leg_style.gd")

enum { GRID, HEAD, TORSO, SHOULDER_NEAR, SHOULDER_FAR, HAND_NEAR, HAND_FAR, HIP_NEAR, HIP_FAR, FOOT_NEAR,
		FOOT_FAR, COUNT }

## One sprite pixel in world px, the scale of the old sprite.
const PIXEL := 2.1

var points := PackedVector2Array()
## Where the eyes look, in cells.
var eyes := Vector2.ZERO
var blink := false
var facing := 1.0
var hidden := false
## Side-on, as it moves along the ground or through the air, instead of facing us.
var turned := false
## Per hand, 1 while it holds a rope, line or ledge.
var gripping := PackedByteArray([0, 0])
## Drawn arm shapes per arm, empty for an arm drawn to its hand.
var arm_shapes: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array()]
## How the legs are drawn, the style the walk comes from.
var legs: LegStyle


func _init() -> void:
	points.resize(COUNT)


func copy_from(other: RefCounted) -> void:
	points = other.points.duplicate()
	eyes = other.eyes
	blink = other.blink
	facing = other.facing
	hidden = other.hidden
	turned = other.turned
	gripping = other.gripping.duplicate()
	arm_shapes = other.arm_shapes.duplicate()
	legs = other.legs


## Writes the blend of a and b at t into this pose. What is not a position switches at once, and a turn shows the
## new side straight away, since the grid mirrors and the old anchors mean nothing on it. A gripping hand stays on
## what it holds, which is drawn where it is in b.
func blend(a: RefCounted, b: RefCounted, t: float) -> void:
	if a.facing != b.facing:
		copy_from(b)
		return
	for i in COUNT:
		points[i] = a.points[i].lerp(b.points[i], t)
	for i in 2:
		if b.gripping[i] == 1:
			points[HAND_NEAR + i] = b.points[HAND_NEAR + i]
	eyes = a.eyes.lerp(b.eyes, t)
	blink = b.blink
	facing = b.facing
	hidden = b.hidden
	turned = b.turned
	gripping = b.gripping
	arm_shapes = b.arm_shapes
	legs = b.legs
