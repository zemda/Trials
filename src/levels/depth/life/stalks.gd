class_name Stalks
extends Sprite2D
## Grass or reeds that stand on the ground: the wind leans them, whoever runs through bends them.

signal brushed(force: float)

const STIFFNESS := 120.0
const DAMPING := 6.0
const RUN := 160.0
const RUSTLE_TICKS := 14

static var _rustled := 0

## one is picked by the place
@export var variants: Array[Texture2D] = []
@export_range(0.0, 1.0) var sway := 0.22
## px to each side in which the player bends them, 0 for none
@export var reach := 18.0
@export_range(0.0, 1.5) var bend := 0.75

var _lean := 0.0
var _before := 0.0
var _speed := 0.0
var _player: Node2D
var _player_x := 0.0


func _ready() -> void:
	texture = variants[hash(Vector2i(global_position.round())) % variants.size()]
	centered = false
	offset = Vector2(-texture.get_width() * 0.5, -texture.get_height() + 1.0)
	_player = get_tree().get_first_node_in_group(DepthContext.PLAYER_GROUP) as Node2D
	var enabler := VisibleOnScreenEnabler2D.new()
	enabler.rect = get_rect()
	add_child(enabler)


func _physics_process(delta: float) -> void:
	var target := sway * Breeze.at(global_position.x)
	if reach > 0.0 and is_instance_valid(_player):
		target += bend * _brushed(delta)
	_before = _lean
	_speed += ((target - _lean) * STIFFNESS - _speed * DAMPING) * delta
	_lean += _speed * delta


func _process(_delta: float) -> void:
	set_instance_shader_parameter(&"lean", lerpf(_before, _lean, Engine.get_physics_interpolation_fraction()))


func _brushed(delta: float) -> float:
	var run := (_player.global_position.x - _player_x) / delta
	_player_x = _player.global_position.x
	var away := global_position - _player.global_position
	if absf(away.y) > reach or absf(away.x) > reach:
		return 0.0
	_rustle(minf(absf(run) / RUN, 1.0))
	return (1.0 - absf(away.x) / reach) * (clampf(run / RUN, -1.0, 1.0) + 0.4 * signf(away.x))


func _rustle(force: float) -> void:
	var tick := Engine.get_physics_frames()
	if force > 0.2 and tick - _rustled >= RUSTLE_TICKS:
		_rustled = tick
		brushed.emit(force)
