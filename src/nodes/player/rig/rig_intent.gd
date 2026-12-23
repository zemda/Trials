class_name RigIntent
extends RefCounted
## What the active mode asks of the body this tick. Cleared before every tick, so a mode only states what it wants.
## of two limbs the first is on the side he faces

enum Feet { GROUND, FREE }

## an arm that just hangs from the shoulder
const HANGING := Vector2.INF

var feet := Feet.GROUND
## Free feet targets relative to their hips, in facing space.
var foot_targets := PackedVector2Array([Vector2(0, 9), Vector2(0, 9)])
## Hz
var foot_follow := 9.0
var foot_damping := 0.6
## how much further back the rear foot stands (px)
var stance := 0.0
## in world px, or HANGING
var hands := PackedVector2Array([HANGING, HANGING])
## 1 holds the hand exactly on its target, as on a rope.
var gripping := PackedByteArray([0, 0])
var hand_follow := 7.0
var hand_damping := 0.5
## head ahead of the hips, px
var lean := 0.0
var crouch := 0.0
## rad, positive with the head to the right
var tilt := 0.0
var shift := Vector2.ZERO
var facing := 1.0
## 0 towards us, 1 all the way to the side he faces
var turn := 0.5
var look := Vector2.ZERO
var eyes_shut := false
var hidden := false
## hanging or flung along, the spine gets long and does not fold
var stretched := false
var arms_up := false
## the mode has springs of its own for its shift, nothing follows it once more
var placed := false
## he hangs still, then he breathes and looks about as when he stands
var resting := false
## the line of the hook ends in his fists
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


## limb to side of the screen (0 left, 1 right) and back
func side_of(limb: int) -> int:
	return 1 - limb if facing > 0.0 else limb
