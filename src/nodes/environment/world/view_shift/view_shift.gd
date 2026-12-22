class_name ViewShift
extends Area2D
## while the player is in here the view rests off him, towards what he should see

const TILE := 16.0

## in tiles
@export var size := Vector2i(14, 30)
## in tiles, right and down
@export var shift := Vector2(0.0, 7.0)

var _player: Player

@onready var _shape: CollisionShape2D = $Shape


func _ready() -> void:
	var box := RectangleShape2D.new()
	box.size = Vector2(size) * TILE
	_shape.shape = box
	set_physics_process(false)
	body_entered.connect(_hold.bind(true))
	body_exited.connect(_hold.bind(false))


func _physics_process(_delta: float) -> void:
	_player.camera.ride(shift * TILE / CameraLead.SECONDS_AHEAD)


func _hold(body: Node2D, inside: bool) -> void:
	_player = body as Player
	set_physics_process(inside)
