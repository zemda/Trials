class_name HoundSheet
extends CreatureSheet
## the parts of a hound, how long its bones are and how it runs. another breed is another one of these

## how far its place is over the floor
@export var above := 7.0
## how long and how high it is
@export var size := Vector2.ONE
@export var fore_bones := Vector2(5.8, 5.8)
@export var hind_bones := Vector2(5.4, 5.2)
## a cycle of steps, slow and fast (px)
@export var stride := Vector2(26.0, 62.0)
## how high it lifts its feet, slow and fast (px)
@export var lift := Vector2(2.5, 5.0)
## when in the cycle each foot comes down in a gallop: far fore, far hind, near fore, near hind
@export var gallop := PackedFloat32Array([0.52, 0.0, 0.64, 0.12])
