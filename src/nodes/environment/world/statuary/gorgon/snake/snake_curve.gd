class_name SnakeCurve
extends RefCounted

const HAIR := 8
const HANG := 22
const COUNT := HAIR + HANG
const PARTS: Array[int] = [6, 5, 2, 8]
const LENGTH := 900.0
const WAVES := 2.2

var points := PackedVector2Array()

var _held := PackedVector2Array()


func _init() -> void:
	points.resize(COUNT)
	_held.resize(HANG)


func hold(step: Vector2, width: float, thick: float) -> void:
	var middle := step + Vector2(0.0, thick * 0.5)
	var right := middle + Vector2(width * 0.5, 0.0)
	var left := middle - Vector2(width * 0.5, 0.0)
	var places: Array[Vector2] = [Vector2.ZERO, right + Vector2(26.0, -34.0), right, left, held_head(step, width)]
	var ways: Array[Vector2] = [Vector2(0.0, 300.0), Vector2(0.0, 90.0), Vector2(-60.0, 0.0), Vector2(-60.0, 0.0), Vector2(-60.0, -24.0)]
	var at := 0
	for part in PARTS.size():
		for i in PARTS[part]:
			_held[at] = hermite(places[part], places[part + 1], ways[part], ways[part + 1], i / float(PARTS[part]))
			at += 1
	_held[at] = places[-1]


static func held_head(step: Vector2, width: float) -> Vector2:
	return step + Vector2(-width * 0.5 - 40.0, -12.0)


func bend(crown: Vector2, joint: Vector2, head: Vector2, heading: Vector2, tension: float, phase: float, sway: float) -> void:
	for i in HAIR:
		points[i] = hermite(crown, Vector2.ZERO, Vector2(-80.0, -150.0), Vector2(-90.0, 120.0), i / float(HAIR))
	var pull := head.length() * 0.7
	var through := head.normalized() * pull * 0.5
	var free := 1.0 - tension
	var astray := (head - _held[-1]) * tension
	for i in HANG:
		var s := i / float(HANG - 1)
		var at := _held[i]
		if free > 0.0:
			var loose := hermite(Vector2.ZERO, joint, Vector2(0.0, pull * 0.6), through, s * 2.0) if s < 0.5 \
					else hermite(joint, head, through, heading * 130.0, s * 2.0 - 1.0)
			loose.x += sway * sin(phase - s * WAVES * TAU) * sin(s * PI)
			at = loose.lerp(at, tension)
		points[HAIR + i] = at + astray * s * s


func hang(head: Vector2, tension: float) -> void:
	bend(Vector2.ZERO, joint_to(head), head, Vector2.DOWN, smoothstep(0.0, 1.0, tension), 0.0, 0.0)


static func joint_to(head: Vector2) -> Vector2:
	return TwoBone.bow(Vector2.ZERO, head, LENGTH, signf(-head.x) * 0.35)


static func hermite(from: Vector2, to: Vector2, leaves: Vector2, arrives: Vector2, t: float) -> Vector2:
	var t2 := t * t
	var t3 := t2 * t
	return from * (2.0 * t3 - 3.0 * t2 + 1.0) + leaves * (t3 - 2.0 * t2 + t) + to * (3.0 * t2 - 2.0 * t3) + arrives * (t3 - t2)
