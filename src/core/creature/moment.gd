class_name Moment
extends Resource
## where the weights of a body want to be, from some share of a state on

@export var state := &""
## share of the state it begins at
@export_range(0.0, 1.0) var from := 0.0
## seconds until it wants it fully
@export_range(0.0, 4.0) var takes := 0.0
## one for each weight, for a body that looks right and stands at zero
@export var places := PackedVector2Array()
## how far each weight goes up and down, and how late in the beat
@export var swing := PackedVector2Array()
## beats a second, below zero so many in a cycle of the steps
@export var beat := 1.0
## how much of its look goes to what it noticed
@export_range(0.0, 1.0) var heed := 0.0
## how far the feet stand apart more than at rest (px)
@export var spread := 0.0
## all springs this much faster
@export_range(0.5, 4.0) var haste := 1.0
## nothing moves any more, the last of every warning
@export var still := false
