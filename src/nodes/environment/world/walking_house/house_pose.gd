class_name HousePose
extends RefCounted

const LONG_AGO := 100.0

# x along the row, y behind the play plane
var at := Vector2.ZERO
var sink := 0.0
var edge := 0.0
var flare := 0.0
# 1 asleep
var dark := 0.0
# px of fog before it, more than its place has
var haze := 0.0
# share of its windows that burn
var lit := 1.0
# rad
var slant := 0.0
# s it has been swimming, and how much of a wake it draws
var swum := 0.0
var wake := 0.0
var feet := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
# the ground under each of them
var grounds := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
# seconds on the ground, below 0 the share of the step it is in
var rests := PackedFloat32Array([LONG_AGO, LONG_AGO, LONG_AGO, LONG_AGO])


# the gait may have walked further than the picture shows
func take_feet(gait: HouseGait, ahead := 0.0, lifted := 0.0) -> void:
	for i in feet.size():
		feet[i] = gait.feet[i].at + Vector3(-ahead, lifted, 0.0)
		grounds[i] = gait.feet[i].ground
		rests[i] = -gait.feet[i].progress() if gait.feet[i].swings else gait.feet[i].rests


func push_back(by: float) -> void:
	at.y += by
	for i in feet.size():
		feet[i].z += by


func copy_from(other: HousePose) -> void:
	at = other.at
	sink = other.sink
	edge = other.edge
	flare = other.flare
	dark = other.dark
	haze = other.haze
	lit = other.lit
	slant = other.slant
	swum = other.swum
	wake = other.wake
	for i in feet.size():
		feet[i] = other.feet[i]
		grounds[i] = other.grounds[i]
		rests[i] = other.rests[i]


func blend(a: HousePose, b: HousePose, t: float) -> void:
	at = a.at.lerp(b.at, t)
	sink = lerpf(a.sink, b.sink, t)
	edge = lerpf(a.edge, b.edge, t)
	flare = lerpf(a.flare, b.flare, t)
	dark = lerpf(a.dark, b.dark, t)
	haze = lerpf(a.haze, b.haze, t)
	lit = b.lit
	slant = lerpf(a.slant, b.slant, t)
	swum = lerpf(a.swum, b.swum, t)
	wake = lerpf(a.wake, b.wake, t)
	for i in feet.size():
		feet[i] = a.feet[i].lerp(b.feet[i], t)
		grounds[i] = lerpf(a.grounds[i], b.grounds[i], t)
		rests[i] = b.rests[i]


func carry(by: Vector2) -> void:
	at += by
