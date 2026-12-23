class_name HandPose
extends Resource
## how the hand is held, in radians

## about its own length, 0 edge on with the palm down, a quarter turn shows its back
@export var roll := 0.36
## leans away from us
@export var back := 0.0
## against the forearm in the picture
@export var bend := 0.0
@export var splay := 0.05
## of the three joints of a finger
@export var flex := Vector3(0.02, 0.05, 0.06)
## away from the palm, into it
@export var thumb := Vector2(0.7, 0.55)
