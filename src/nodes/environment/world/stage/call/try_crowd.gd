class_name TryCrowd
extends Node2D
## All his tries at one scene at once, let down on their strings. What failed hangs where it failed, the one that made it comes last and walks through them.

## where they play, the picture of the scene is made smaller to fit in
@export var boards := Rect2(-384.0, -320.0, 768.0, 320.0)
## s for the longest of them, so long ones are played faster or lose their beginning
@export var plays_for := 4.6
@export var fastest := 2.5
## s the one that made it starts after them
@export var last_waits := 1.2
@export var bows_for := 1.6
## s to let one down
@export var comes_in := 0.8
## s from the first of them to the last
@export var apart := 0.4
@export var smallest := 0.35
## he himself stays that large in a small picture of the scene
@export var figures_at_least := 0.8
@export var tone := Color(1.08, 1.08, 1.1)
@export var tone_of_last := Color(1.25, 1.24, 1.2)
@export var wood: Material

## px below the lowest ground where the strings hold who falls
const CAUGHT := 40.0
const OVER_HEAD := 40.0
const SETTLES := 0.12
## px beside its place and above the boards where one still hangs unseen
const ASIDE := 34.0
const UNSEEN := 130.0
const STRINGS_SEEN := 0.32
const STRINGS_OF_ALL := 0.9

var time := 0.0
var puppets: Array[TryPuppet] = []

var _ground: ChalkGround
var _turn := 0
var _tries: Array[RecordedPlayer] = []
var _done := 0
var _box := Rect2()
var _acts_until := 0.0

@onready var _room: SubViewport = $Room


func fill(tries: Array[RecordedPlayer]) -> void:
	prepare(tries)
	while not is_prepared():
		prepare_next()


func prepare(tries: Array[RecordedPlayer]) -> void:
	clear()
	_tries = tries
	_ground = ChalkGround.new()
	add_child(_ground)


func is_prepared() -> bool:
	return _done > _tries.size() * 2


## one of them is hung up or measured
func prepare_next() -> void:
	var many := _tries.size()
	if _done < many:
		_add(_tries[_done], _done, _done == many - 1)
	elif _done < many * 2:
		_measure(puppets[_done - many])
	else:
		_room.add_child(_ground.body())
		_fit()
	_done += 1


func clear() -> void:
	for child in get_children() + _room.get_children():
		if child != _room:
			child.queue_free()
	_ground = null
	puppets.clear()
	_tries = []
	_done = 0
	_box = Rect2()
	_turn = 0
	time = 0.0
	_acts_until = 0.0


func lasts() -> float:
	return _acts_until + bows_for


func _add(track: RecordedPlayer, nth: int, is_last: bool) -> void:
	var puppet := TryPuppet.new()
	add_child(puppet)
	puppet.act_in(_room, track, nth)
	puppet.waits = last_waits if is_last else 0.0
	puppet.comes_in = comes_in
	puppet.stands_at = puppet.waits - SETTLES
	if not is_last:
		puppet.stands_at -= apart * (1.0 - (nth + 1.0) / (_tries.size() - 1.0))
	time = minf(time, puppet.comes_at())
	var seconds := track.size() / GhostRecorder.SAMPLE_RATE
	puppet.rate = clampf(seconds / plays_for, 1.0, fastest)
	puppet.first_sample = maxf(puppet.last_sample - plays_for * puppet.rate * GhostRecorder.SAMPLE_RATE, 0.0)
	puppet.material = wood
	puppet.strings_seen = STRINGS_SEEN if is_last else minf(STRINGS_SEEN, STRINGS_OF_ALL / sqrt(_tries.size()))
	puppet.modulate = tone_of_last if is_last else tone
	puppet.z_index = 1 if is_last else 0
	for row in range(int(puppet.first_sample), track.size()):
		if FigureState.has(track.figure_at(row), 0):
			var after := (row - puppet.first_sample) / (puppet.rate * GhostRecorder.SAMPLE_RATE)
			_ground.tread(track.place_at(row), puppet.waits + after if after > 0.0 else puppet.stands_at)
	puppets.append(puppet)


func _measure(puppet: TryPuppet) -> void:
	var low := _ground.lowest()
	if is_finite(low):
		_catch(puppet, low + CAUGHT)
	if not _box.has_area():
		_box = Rect2(puppet.track.place_at(0), Vector2.ONE * 0.01)
	for row in range(int(puppet.first_sample), int(puppet.last_sample) + 1):
		_box = _box.expand(puppet.track.place_at(row))
	_acts_until = maxf(_acts_until, puppet.ends_at())


func _fit() -> void:
	var deepest := maxf(_box.end.y, _ground.lowest())
	var box := _box.grow_individual(16.0, OVER_HEAD, 16.0, 0.0)
	box.end.y = deepest
	var size := clampf(minf(boards.size.x / box.size.x, boards.size.y / box.size.y), smallest, 1.0)
	scale = Vector2.ONE * size
	position = Vector2(boards.get_center().x - box.get_center().x * size, boards.end.y - box.end.y * size)
	for i in puppets.size():
		var puppet := puppets[i]
		var above := (boards.position.y - UNSEEN - position.y) / size - puppet.track.place_between(puppet.first_sample).y
		puppet.comes_from = Vector2(ASIDE * sqrt(puppets.size()) * (fposmod(i * 0.618 + 0.8, 1.0) * 2.0 - 1.0), above)
		puppet.ceiling = (boards.position.y - 400.0 - position.y) / size
		puppet.scale = Vector2.ONE * maxf(figures_at_least / size, 1.0)


func _catch(puppet: TryPuppet, depth: float) -> void:
	for row in range(int(puppet.first_sample), int(puppet.last_sample)):
		if puppet.track.place_at(row).y > depth:
			puppet.last_sample = row
			return


func _physics_process(delta: float) -> void:
	time += delta
	_turn = 1 - _turn
	var rest := time - _acts_until
	for i in puppets.size():
		var puppet := puppets[i]
		if puppet.hangs():
			puppet.swing(delta)
			if rest > 0.0:
				puppet.thank(clampf(rest / 0.5, 0.0, 1.0), sin(clampf((rest - 0.4) / (bows_for - 0.6), 0.0, 1.0) * PI))
		elif time >= puppet.comes_at() and (i % 2 == _turn or puppet.is_new()):
			# every other tick
			puppet.act(time, delta * 2.0)
			if time >= puppet.ends_at():
				puppet.hang()
	if _ground != null:
		_ground.show_until(time)


func _process(_delta: float) -> void:
	var fraction := Engine.get_physics_interpolation_fraction()
	for i in puppets.size():
		puppets[i].show_at((fraction + float(i % 2 != _turn)) * 0.5)
