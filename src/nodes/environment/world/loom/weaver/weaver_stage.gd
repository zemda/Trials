class_name WeaverStage
extends Resource
## How she hangs and what the loom does until the next thread holds her. Clacks are counted from 0 in every bar.

enum Lamps { NEVER, FIRST_FLIGHT, ALWAYS }

## tiles over the floor, the middle of her body
@export var height := 18.0
## tiles over the floor, the ledge he comes back on
@export var back_at := 18.0
## tiles from the middle, another place for every stage: a guide is found by where he comes back
@export var back_from := 13.0
## clacks until all starts over
@export var bar := 2
## the clacks a leg comes down on
@export var stabs_on := PackedInt32Array()
## clacks she jerks up on, for one each
@export var up_on := PackedInt32Array()
@export var up_to := 14.0
@export var loom_runs := true
@export var floor_shifts := false
## clacks the shuttle flies on
@export var shuttle_on := PackedInt32Array()
## when the ledge his next flight has to end on has a light
@export var lamps := Lamps.NEVER
