class_name GiantPalm
extends StoneLift
## The palm of the giant at the end of the street. With somebody on it it goes up, empty it comes back down for him.

## px it goes up
@export var rise := 480.0
## px per s with him on it, and empty on the way back
@export var speed := 116.0
@export var back := 260.0

@onready var _tips: CollisionShape2D = $Tips
@onready var _cuff: CollisionShape2D = $Cuff
@onready var _edge: Sprite2D = $Edge


func move(delta: float, who: Player) -> void:
	var carries := holds(who)
	climb(rise if carries else 0.0, speed if carries else back, delta, who)


func halt() -> void:
	super()
	_edge.position.y = 0.0


## its end at the wrist, in the world
func tail() -> Vector2:
	return global_position + Vector2(size.x, 0.0)


func _place() -> void:
	super()
	_edge.position.y = height - _shown
	var up := height > 6.0
	_tips.disabled = not up or height > rise - 6.0
	_cuff.disabled = not up
