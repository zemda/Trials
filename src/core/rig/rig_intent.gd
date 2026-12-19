extends RefCounted
## What the active mode asks of the body this tick. Cleared before every tick, so a mode only states what it wants.

enum Feet { GROUND, FREE }

var feet := Feet.GROUND
## Free feet targets relative to their hips, in facing space.
var foot_targets := PackedVector2Array([Vector2(0, 9), Vector2(0, 9)])
## How fast free feet follow their targets (Hz).
var foot_follow := 9.0
## Hand targets in world space, near hand first.
var hands := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
## 1 holds the hand exactly on its target, as on a rope.
var gripping := PackedByteArray([0, 0])
var hand_follow := 10.0
var hand_bounce := 0.55
## How far the head leans forward of the hips (px).
var lean := 0.0
## How far the hips sink (px).
var crouch := 0.0
var facing := 1.0
var look := Vector2.ZERO
var hidden := false


func clear(facing_now: float, look_at: Vector2) -> void:
	feet = Feet.GROUND
	foot_follow = 9.0
	gripping[0] = 0
	gripping[1] = 0
	hand_follow = 10.0
	hand_bounce = 0.55
	lean = 0.0
	crouch = 0.0
	facing = facing_now
	look = look_at
	hidden = false
