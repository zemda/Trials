class_name Landing
extends CPUParticles2D
## A burst of what the map is made of where the player lands hard. Its place in the scene is how far from his feet, on a plane of the vista from where his feet are seen.

## px/s he has to fall
@export var hard := 240.0
## Rectangles on the plane or in the level with something to throw, empty for everywhere.
@export var bounds: Array[Rect2] = []

var _twin: CPUParticles2D
var _player: Player

@onready var _from_feet := position


func _ready() -> void:
	_twin = duplicate(0)
	add_child(_twin)
	_player = get_tree().get_first_node_in_group(DepthContext.PLAYER_GROUP) as Player
	if _player != null:
		_player.landed.connect(_on_landed)


# the twin takes over while the first burst still flies
func _on_landed(speed: float) -> void:
	var plane := get_viewport() as VistaPlane
	var feet := _player.global_position if plane == null else plane.behind(_player.global_position)
	var spot := feet + _from_feet
	if speed < hard or (not bounds.is_empty() and ZoneArea.depth_in(bounds, spot) < 0.0):
		return
	var burst: CPUParticles2D = _twin if emitting else self
	burst.global_position = spot
	burst.reset_physics_interpolation()
	burst.seed += 1
	burst.restart()
