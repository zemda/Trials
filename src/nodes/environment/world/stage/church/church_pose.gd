class_name ChurchPose
extends RefCounted
## What of the church is drawn before him.

# x along the way, y behind the play plane
var at := Vector2.ZERO
var floor_y := 0.0
var cross := Vector2.ZERO
var swing := 0.0
var glow := 0.0


func copy_from(other: ChurchPose) -> void:
	at = other.at
	floor_y = other.floor_y
	cross = other.cross
	swing = other.swing
	glow = other.glow


func blend(a: ChurchPose, b: ChurchPose, t: float) -> void:
	at = a.at.lerp(b.at, t)
	floor_y = lerpf(a.floor_y, b.floor_y, t)
	cross = a.cross.lerp(b.cross, t)
	swing = lerpf(a.swing, b.swing, t)
	glow = b.glow


func carry(by: Vector2) -> void:
	at.x += by.x
	floor_y += by.y
	cross += by
