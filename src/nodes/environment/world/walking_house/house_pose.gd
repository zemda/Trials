class_name HousePose
extends RefCounted

const LONG_AGO := 100.0

var at := Vector2.ZERO
var sink := 0.0
var edge := 0.0
var flare := 0.0
var dark := 0.0
var haze := 0.0
var lit := 1.0
var slant := 0.0
var swum := 0.0
var wake := 0.0
var feet := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO])
var grounds := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var rests := PackedFloat32Array([LONG_AGO, LONG_AGO, LONG_AGO, LONG_AGO])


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
