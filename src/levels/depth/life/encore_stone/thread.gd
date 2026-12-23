extends Line2D
## A string that holds one of them and goes up into the dark.

## where it holds in each of the pictures
@export var holds: PackedVector2Array

@onready var _held: Sprite2D = get_parent()
@onready var _up := points[1] - points[0]


func _ready() -> void:
	_held.frame_changed.connect(_hold)
	_hold()


func _hold() -> void:
	points = PackedVector2Array([holds[_held.frame], holds[_held.frame] + _up])
