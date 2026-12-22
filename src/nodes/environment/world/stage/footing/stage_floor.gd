class_name StageFloor
extends StaticBody2D
## floor from above that knows who stands on it, its place is the left end of its top

const TILE := 16.0
const THICK := 6.0

@export var stage: TakeStage
## tiles
@export_range(1, 62) var length := 16

@onready var _shape: CollisionShape2D = $Shape


func _ready() -> void:
	# after he and the puppets have moved
	process_physics_priority = 5
	var box := RectangleShape2D.new()
	box.size = Vector2(length * TILE, THICK)
	_shape.shape = box
	_shape.position = box.size / 2.0


## where each of them stands, px from the left end
func standing() -> PackedFloat32Array:
	var found := PackedFloat32Array()
	if stage.player.is_on_floor() and not stage.player.is_dead:
		_note(stage.player.global_position, found)
	for puppet in stage.cast.puppets:
		if puppet.is_on_its_feet():
			_note(puppet.global_position, found)
	return found


func _note(feet: Vector2, found: PackedFloat32Array) -> void:
	var at := to_local(feet)
	if at.x > -THICK and at.x < length * TILE + THICK and at.y > -12.0 and at.y < 4.0:
		found.append(at.x)
