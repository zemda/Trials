class_name RigSpine
extends RefCounted
## hips, chest and head, each sprung above the one before it

## each from the end of the one below
const HIPS := Vector2(0.0, -6.0) * RigPose.CELL
const TORSO := Vector2(0.0, -10.0) * RigPose.CELL
## what a hanging body turns about, the middle of its hitbox
const PIVOT := Vector2(0.0, -15.0) * RigPose.CELL
## half a head, it leans over the chest but never turns
const HEAD := Vector2(0.0, -8.0) * RigPose.CELL
const HEAD_TILT := 0.6
const GLANCE := RigPose.CELL
const HALF_HEAD := 12.0 * RigPose.CELL
const HALF_TORSO := 8.0 * RigPose.CELL

var hips := Vector2.ZERO
var chest := Vector2.ZERO
var head := Vector2.ZERO
## positive with the head to the right (rad)
var tilt := 0.0

var _hips: RigMass
var _chest: RigMass
var _head: RigMass
var _tilt: RigSpring
var _lowest := 0.0
var _give_air := Vector3.ZERO
var _give_stretched := Vector3.ZERO


func _init(settings: SpineSettings) -> void:
	_lowest = settings.hips_lowest * RigPose.CELL
	_give_air = settings.give_air * RigPose.CELL
	_give_stretched = settings.give_stretched * RigPose.CELL
	_hips = _mass(settings.hips_hz, settings.hips_damping, settings.hips_limits)
	_chest = _mass(settings.chest_hz, settings.chest_damping, settings.chest_limits)
	_head = _mass(settings.head_hz, settings.head_damping, settings.head_limits)
	_tilt = RigSpring.new(settings.tilt_hz, settings.tilt_damping)


func reset(stand: Vector2) -> void:
	tilt = 0.0
	_tilt.snap(0.0)
	hips = _hips.snap(stand + HIPS)
	chest = _chest.snap(hips + TORSO)
	head = _head.snap(chest)


func step(stand: Vector2, carried: Vector2, intent: RigIntent, habits: RigHabits, sink: float, delta: float) -> void:
	tilt = _tilt.step(intent.tilt, delta)
	var give := _give_stretched if intent.stretched \
			else _give_air if intent.feet == RigIntent.Feet.FREE else Vector3.INF
	var lean := Vector2(intent.lean * intent.facing * 0.5, 0.0)
	var hips_were := hips
	var chest_was := chest
	var seat := stand + PIVOT + (HIPS - PIVOT).rotated(tilt) + Vector2(habits.weight, intent.crouch)
	hips = _hips.step(seat, delta, carried, give.x)
	hips.y = minf(hips.y + sink, stand.y - _lowest)
	var upright := Vector2(lean.x - habits.weight * 0.5, -habits.chest)
	chest = _chest.step(hips + TORSO.rotated(tilt) + upright, delta, carried + hips - hips_were, give.y)
	var neck := HEAD.rotated(tilt * HEAD_TILT) - HEAD
	var nod := Vector2(lean.x + habits.glance * intent.facing * GLANCE, habits.chest - habits.head)
	head = _head.step(chest + neck + nod, delta, carried + chest - chest_was, give.z)


## gravity pulls every part alike, so nothing hangs back in a free fall (px/s)
func fall(speed: float) -> void:
	_hips.velocity.y += speed
	_chest.velocity.y += speed
	_head.velocity.y += speed


func keep_in(room: RigRoom) -> void:
	hips.x = room.fit(hips.x, HALF_TORSO)
	chest.x = room.fit(chest.x, HALF_TORSO)
	head.x = room.fit(head.x, HALF_HEAD)


func carry(by: Vector2) -> void:
	hips += by
	chest += by
	head += by


func _mass(hz: Vector2, damping: Vector2, limits: Rect2) -> RigMass:
	return RigMass.new(hz, damping, Rect2(limits.position * RigPose.CELL, limits.size * RigPose.CELL))
