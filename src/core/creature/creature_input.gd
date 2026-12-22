class_name CreatureInput
extends RefCounted
## all a body gets to know in a tick, from its live host or from a recording

var place := Vector2.ZERO
## 1 or -1
var facing := 1.0
var state := &""
## share of the state that is over
var progress := 0.0
var on_floor := true
var noticed := false
var ridden := false
## from its place to what it looks at
var look := Vector2.ZERO
## the way it aims or swims (rad), 0 while it does neither
var angle := 0.0
## up to 16 bits that say what kind it is, only the creature reads them
var kind := 0
