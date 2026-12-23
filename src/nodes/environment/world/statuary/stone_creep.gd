class_name StoneCreep
extends Node2D
## Stone climbs up him from his feet while somebody of stone looks him in the face, and falls off as fast. All of him is death.
## One for a level, whoever looks calls stare() in every tick it does.

const GROUP := &"stone_creep"
const PALE := Color(0.78, 0.72, 0.58)
## of him over his feet, and of the edge of the stone under them
const HEIGHT := 38.0
const UNDER := 4.0

## s in a look until he is stone
@export_range(0.05, 2.0) var takes := 0.3

## how much of him is stone
var amount := 0.0

var _stared := false
var _eyes := Vector2.ZERO
## he stands there as stone until he is back
var _is_statue := false
var _player: Player
var _rig: PlayerRig

@onready var _skin: StoneSkin = $Skin
@onready var _crumbs: CPUParticles2D = $Crumbs
@onready var _creeps: SoundFuse = $Creeps
@onready var _sound: SoundCue = $Sound


static func of(node: Node) -> StoneCreep:
	return node.get_tree().get_first_node_in_group(GROUP) as StoneCreep


func _enter_tree() -> void:
	add_to_group(GROUP)
	add_to_group(LevelManager.RESETS)
	# after all who look
	process_physics_priority = 5


func _ready() -> void:
	_player = GameManager.get_player()
	if GameOptions.rig_enabled():
		_rig = _player.get_node(^"Rig") as PlayerRig
	_skin.global_position = Vector2.ZERO
	_rest()


func _exit_tree() -> void:
	_rest()


## from the eyes there
func stare(from: Vector2) -> void:
	if _player.is_dead:
		return
	_stared = true
	_eyes = from
	if amount == 0.0:
		set_physics_process(true)
		set_process(true)


func _physics_process(delta: float) -> void:
	if _player.is_dead:
		return
	amount = move_toward(amount, 1.0 if _stared else 0.0, delta / takes)
	_creeps.global_position = _player.global_position
	_creeps.burn(amount, takes)
	_crumbs.global_position = Vector2(_player.global_position.x, _edge())
	var sheds := not _stared and amount > 0.0
	if sheds and not _crumbs.emitting:
		_sound.say_at(_crumbs.global_position, &"crumbs")
	_crumbs.emitting = sheds
	_stared = false
	if amount == 1.0:
		_turn_to_stone()
	elif amount == 0.0:
		_rest()


func _process(_delta: float) -> void:
	if _is_statue and not _player.is_dead:
		_rest()
		return
	_skin.visible = _rig != null
	if _rig == null:
		_player.animated_sprite_2d.self_modulate = Color.WHITE.lerp(PALE, amount)
		return
	if not _player.is_dead:
		_skin.show_between(_rig.view.last_pose(), _rig.view.current_pose())
	_skin.climb_to(_edge())
	_skin.light(_eyes, 1.0, _player.global_position)


func reset() -> void:
	if not _is_statue:
		_rest()


func _edge() -> float:
	return _player.body_rect().end.y + UNDER - amount * (HEIGHT + UNDER)


func _turn_to_stone() -> void:
	_is_statue = true
	if _rig != null:
		_rig.goes_limp = false
	_sound.say_at(_player.global_position, &"stands")
	_player.die()


func _rest() -> void:
	if _rig == null and amount > 0.0:
		_player.animated_sprite_2d.self_modulate = Color.WHITE
	amount = 0.0
	_stared = false
	_is_statue = false
	_skin.visible = false
	_crumbs.emitting = false
	set_physics_process(false)
	set_process(false)
	if _rig != null:
		_rig.goes_limp = true
