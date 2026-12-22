class_name LooseCannon
extends Gamble
## a gun that has torn itself loose, mouth upwards

## of the barrel's own art, from the pin it turns on
const SEAT := Vector2(0.0, -26.0)

## it shuts the way ahead until he is shot through it, its size and where its middle is, in tiles
@export var grating := Vector2(6.0, 1.0)
@export var grating_at := Vector2(0.0, -4.0)

var _time: AirTime
var _ask := PhysicsPointQueryParameters2D.new()

@onready var _barrel: Node2D = $Barrel
@onready var _blast: CPUParticles2D = $Barrel/Blast
@onready var _grating: StaticBody2D = $Grating
@onready var _splinters: CPUParticles2D = $Splinters


func _ready() -> void:
	super()
	_grating.position = grating_at * TILE
	_grating.propagate_call(&"fit", [grating * TILE])
	_splinters.position = _grating.position
	_splinters.emission_rect_extents = grating * TILE / 2.0
	_time = AirTime.of(self)


# until he is in, it sways with the air like all else here
func _physics_process(delta: float) -> void:
	if _show == null and _time != null:
		_phase = WAITING_PACE * _time.now()
		delta = 0.0
	super(delta)


func _point(lean: float) -> void:
	_barrel.rotation = lean * (_ahead.heading() if lean > 0.0 else -_behind.heading())


func _seat() -> Vector2:
	return _barrel.to_global(SEAT)


func _play() -> void:
	_ask.collision_mask = _player.collision_mask
	super()
	# he sits in it, only his skull looks out
	_barrel.z_index = 4


func _throw(way: GambleWay) -> void:
	super(way)
	_barrel.z_index = 0
	_blast.restart()


# through the grating, and behind the planks where the ship is closed
func _fly_to(to: Vector2) -> void:
	super(to)
	_ask.position = to
	_player.visible = get_world_2d().direct_space_state.intersect_point(_ask, 1).is_empty()
	if _is_lucky and is_instance_valid(_grating) and to.y < _grating.global_position.y:
		_grating.queue_free()
		_splinters.restart()
		_player.camera.shake(5.0, 0.3)
