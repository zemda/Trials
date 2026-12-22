class_name RecallTrail
extends Node
## remembers the last second of the player so recall can put them back where they were

signal sampled
signal charge_changed(charged: bool)
## he goes back in this tick and still stands where he leaves
signal leaving

## a floor in this group does not give the charge back
const NO_GROUND := &"no_ground"
## get_depth() for half a px, it only tells what is left after he was pushed out
const TOUCHING := 0.01

## how far back recall goes
@export var seconds := 1.0
## a press this long before it can fire still counts
@export var buffer := 0.1

var charged := true:
	set(value):
		if charged != value:
			charged = value
			charge_changed.emit(value)

var tape: EchoTape
var sampler: EchoSampler

var _velocities := PackedVector2Array()
var _tick := 0
var _buffer_left := 0.0
var _spent_until := -1

@onready var _player: Player = get_parent()


func _ready() -> void:
	process_physics_priority = 50
	var ticks := roundi(seconds * Engine.physics_ticks_per_second)
	tape = EchoTape.new(ticks + 1)
	_velocities.resize(tape.size)
	sampler = EchoSampler.new(_player)
	_player.player_death.connect(reset)


func _physics_process(delta: float) -> void:
	if _player.is_dead:
		return
	if not _player.abilities.has(PlayerAbilities.RECALL):
		clear()
		return
	_buffer_left = buffer if Input.is_action_just_pressed(AbilityInputs.RECALL) else maxf(_buffer_left - delta, 0.0)
	if not charged and _tick > _spent_until and _stands_on_ground():
		charged = true
	sampler.record(tape, _tick)
	_velocities[_tick % tape.size] = _player.velocity
	_tick += 1
	sampled.emit()


func is_full() -> bool:
	return tape.last_tick - tape.first_tick >= tape.size - 1


func wants() -> bool:
	return charged and _buffer_left > 0.0 and is_full()


func past_tick() -> int:
	return tape.oldest()


func past_position() -> Vector2:
	return tape.position_at(past_tick())


func past_velocity() -> Vector2:
	return _velocities[past_tick() % tape.size]


## true when the spot is inside a solid, a closed gate for one
func past_is_blocked() -> bool:
	var hit := KinematicCollision2D.new()
	return _player.test_move(Transform2D(0.0, past_position()), Vector2.ZERO, hit, 0.0, true) and hit.get_depth() > TOUCHING


## the press is used up but the charge is not
func fizzle() -> void:
	_buffer_left = 0.0
	_player.ability_visuals.recall_fizzle(_player.global_position)


func past_flip() -> bool:
	return tape.flip_at(past_tick())


## the charge is back once the player stands on the ground after the blink
func spend(blink_ticks: int) -> void:
	leaving.emit()
	charged = false
	_buffer_left = 0.0
	_spent_until = _tick + blink_ticks
	clear()


func _stands_on_ground() -> bool:
	if not _player.is_on_floor():
		return false
	for i in _player.get_slide_collision_count():
		if (_player.get_slide_collision(i).get_collider() as Node).is_in_group(NO_GROUND):
			return false
	return true


func clear() -> void:
	tape.clear()
	sampled.emit()


func reset() -> void:
	clear()
	_buffer_left = 0.0
	_spent_until = -1
	charged = true
