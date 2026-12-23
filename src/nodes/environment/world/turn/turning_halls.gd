class_name TurningHalls
extends Node2D
## Turns the halls of a level over. Down stays down: a turn moves the player to the same spot of the copy that hangs
## upside down below the level, and the camera shows that copy the right way up.

signal turned
## he stands again after a turn
signal landed

const GROUP := &"turning_halls"
const GROUND := ^"Map/base"
const COPY := ^"Map/turned"
## how far a body that lay along a wall may be moved to stand
const STAND_ROOM := 12

## y of a spot plus y of the same spot in the copy
@export var mirror_sum := 0.0
@export var frames: Array[Rect2] = []

var mirror: HallMirror

var _level: LevelManager
var _player: Player
var _hung_over := false
var _in_flight := false

@onready var _light: TurnLight = $Light


static func of(node: Node) -> TurningHalls:
	return node.get_tree().get_first_node_in_group(GROUP) as TurningHalls


func _enter_tree() -> void:
	add_to_group(GROUP)
	_level = LevelManager.of(self)


func _ready() -> void:
	# after the player has moved
	process_physics_priority = 1
	_player = GameManager.get_player()
	mirror = HallMirror.new(mirror_sum, frames, _player)
	var depth := _level.depth()
	if depth != null:
		depth.dressed.connect(_on_dressed)
	# started without the menu the player comes after the level
	if not _player.is_node_ready():
		await _player.ready
	_player.camera.follower = HallCamera.new(_player.camera, _player, mirror)


func _exit_tree() -> void:
	if is_instance_valid(_player):
		_player.camera.follower = null


## the ceiling is the floor from now on, or the other way round
func turn_over() -> void:
	_go(mirror.flip)
	_player.camera.go_over()
	_keep_up()
	_light.flare()
	turned.emit()


## a wall is the floor from now on, the place around it stands a second time turned like that
func stand_up(place: Transform2D) -> void:
	_go(place * mirror.picture())
	_make_room()
	_player.camera.cut()
	_light.go_out()


func _physics_process(_delta: float) -> void:
	if _in_flight and _player.is_on_floor():
		_in_flight = false
		landed.emit()


func _process(_delta: float) -> void:
	_keep_up()


# with the planes, also when he came back at a flag of the other hall
func _keep_up() -> void:
	if mirror.over == _hung_over:
		return
	_hung_over = mirror.over
	_light.point_down(_hung_over)
	_hang()


func _hang() -> void:
	var picture := mirror.picture()
	for scenery: Node in [_level.depth(), _level.get_node_or_null(^"Background")]:
		if scenery != null:
			scenery.call(&"hang", picture)


# between two ticks, so the flight goes on without a jump
func _go(map: Transform2D) -> void:
	var middle := _player.body_rect().get_center()
	_player.launch(map.basis_xform(_player.velocity))
	_player.teleport(map * middle + _player.global_position - middle)
	_in_flight = true


func _make_room() -> void:
	var body := _player.body_rect()
	var space := PhysicsShapeQueryParameters2D.new()
	space.shape = RectangleShape2D.new()
	space.shape.size = body.size
	space.collision_mask = _player.collision_mask
	space.exclude = [_player.get_rid()]
	for shift in STAND_ROOM:
		for side: Vector2 in [Vector2.UP, Vector2.DOWN]:
			space.transform = Transform2D(0.0, body.get_center() + side * shift)
			if get_world_2d().direct_space_state.intersect_shape(space, 1).is_empty():
				_player.teleport(_player.global_position + side * shift)
				return


# the ground's skin draws its pattern where the upright hall has it
func _on_dressed() -> void:
	_hang()
	var skin := (_level.get_node(GROUND) as TileMapLayer).material as ShaderMaterial
	if skin == null:
		return
	var hung := skin.duplicate() as ShaderMaterial
	hung.set_shader_parameter(&"mirror_sum", mirror_sum)
	(_level.get_node(COPY) as TileMapLayer).material = hung
