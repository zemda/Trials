class_name RigIntent
extends RefCounted
## of two limbs the first is on the side he faces

enum Feet { GROUND, FREE }

const HANGING := Vector2.INF

var feet := Feet.GROUND
var foot_targets := PackedVector2Array([Vector2(0, 9), Vector2(0, 9)])
var foot_follow := 9.0
var foot_damping := 0.6
var stance := 0.0
var hands := PackedVector2Array([HANGING, HANGING])
var gripping := PackedByteArray([0, 0])
var hand_follow := 7.0
var hand_damping := 0.5
var lean := 0.0
var crouch := 0.0
var tilt := 0.0
var shift := Vector2.ZERO
var facing := 1.0
var turn := 0.5
var look := Vector2.ZERO
var eyes_shut := false
var hidden := false
var stretched := false
var arms_up := false
## the mode has springs of its own for its shift, nothing follows it once more
var placed := false
var resting := false
var line_in_hand := false


func clear(facing_now: float, look_at: Vector2) -> void:
	feet = Feet.GROUND
	foot_follow = 9.0
	foot_damping = 0.6
	stance = 0.0
	hands.fill(HANGING)
	gripping.fill(0)
	hand_follow = 7.0
	hand_damping = 0.5
	lean = 0.0
	crouch = 0.0
	tilt = 0.0
	shift = Vector2.ZERO
	facing = facing_now
	turn = 0.5
	look = look_at
	eyes_shut = false
	hidden = false
	stretched = false
	arms_up = false
	placed = false
	resting = false
	line_in_hand = false


func side_of(limb: int) -> int:
	return 1 - limb if facing > 0.0 else limb
