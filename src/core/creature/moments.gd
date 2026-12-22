class_name Moments
extends Resource
## what a body does in every state of its host

## for each weight: Hz across, Hz up, damping across, damping up
@export var springs := PackedVector4Array()
## how much of a jolt of the body each weight feels, 1 all of it
@export var feels := PackedVector2Array()
@export var list: Array[Moment] = []

var _of: Dictionary[StringName, Array] = {}


## in the order they begin
func of(state: StringName) -> Array:
	if _of.is_empty():
		for moment in list:
			if not _of.has(moment.state):
				_of[moment.state] = []
			_of[moment.state].append(moment)
	return _of.get(state, [])
