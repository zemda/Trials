class_name EitherAirLaw
extends WorldLaw
## time passes while he or one of the puppets is in the air, between two rounds it goes back

## the scenes whose puppets count
@export var stages: Array[TakeStage]
## seconds the set takes to go back
@export_range(0.1, 2.0) var returns_in := 0.8
## once he has got where a scene wanted him, time runs by itself
@export var comes_on := false

var _player: Player:
	get:
		return GameManager.get_player()
var _round_is_over := false
var _owed := 0
var _step := 0
var _has_stood := false


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	# their casts are not there yet
	_listen.call_deferred()


func reset() -> void:
	_round_is_over = false
	_owed = 0
	_has_stood = false


func pace() -> int:
	if _player.is_dead or not _player.is_physics_processing():
		_has_stood = false
		return 0
	_has_stood = _has_stood or _player.is_on_floor()
	if _round_is_over:
		_measure()
	if _owed > 0:
		return -_go_back()
	var is_up := _has_stood and not _player.is_on_floor()
	for stage in stages:
		if not stage.can_process():
			continue
		if comes_on and stage.is_played:
			return 1
		if stage.cast.is_caught:
			return 0
		is_up = is_up or stage.cast.puppets.any(_is_in_air)
	return 1 if is_up else 0


func _listen() -> void:
	for stage in stages:
		stage.began.connect(_set_back)
		stage.cast.round_began.connect(func() -> void: _round_is_over = true)


# the curtain is down
func _set_back() -> void:
	reset()
	for clock in _clocks():
		clock.reset()


func _measure() -> void:
	_round_is_over = false
	for clock in _clocks():
		if clock.area().has_point(_player.global_position):
			_owed = maxi(_owed, clock.ticks)
		else:
			clock.reset()
	_step = ceili(_owed / (returns_in * Engine.physics_ticks_per_second))


func _go_back() -> int:
	var back := mini(_step, _owed)
	_owed -= back
	# these take no time back from the law
	for clock: RoomClock in get_tree().get_nodes_in_group(FrontClock.FRONTS):
		clock.ticks -= back
	return back


func _clocks() -> Array[RoomClock]:
	var clocks: Array[RoomClock] = []
	clocks.assign(get_tree().get_nodes_in_group(RoomClock.GROUP) + get_tree().get_nodes_in_group(FrontClock.FRONTS))
	return clocks


func _is_in_air(puppet: TakePuppet) -> bool:
	if not puppet.knows_a_take() or puppet.is_held:
		return false
	return puppet.tick < puppet.begins() + puppet.part.samples and puppet.is_in_air(puppet.sample())
