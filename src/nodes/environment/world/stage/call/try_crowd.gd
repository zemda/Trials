class_name TryCrowd
extends Node2D
## All his tries at one scene at once. What failed hangs where it failed, the one that made it sets out last and walks through them.

## where they play, the picture of the scene is made smaller to fit in
@export var boards := Rect2(-384.0, -320.0, 768.0, 320.0)
## s for the longest of them, so long ones are played faster or lose their beginning
@export var plays_for := 4.6
@export var fastest := 2.5
## s the one that made it starts after them
@export var last_waits := 1.2
@export var bows_for := 1.6
@export var smallest := 0.35
@export var tone := Color(0.62, 0.6, 0.62)
@export var tone_of_last := Color(1.25, 1.2, 1.1)
@export var wood: Material

## px below the lowest ground where the strings hold who falls
const CAUGHT := 40.0
const OVER_HEAD := 40.0
const STRINGS_SEEN := 0.32
const STRINGS_OF_ALL := 0.9

var time := 0.0
var puppets: Array[TryPuppet] = []

var _ground: ChalkGround
var _turn := 0
var _many := 1
var _acts_until := 0.0

@onready var _room: SubViewport = $Room


func fill(tries: Array[RecordedPlayer]) -> void:
	clear()
	_many = tries.size()
	_ground = ChalkGround.new()
	add_child(_ground)
	for i in tries.size():
		_add(tries[i], i, i == tries.size() - 1)
	_room.add_child(_ground.body())
	_fit()


func clear() -> void:
	for child in get_children() + _room.get_children():
		if child != _room:
			child.queue_free()
	puppets.clear()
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
	var seconds := track.size() / GhostRecorder.SAMPLE_RATE
	puppet.rate = clampf(seconds / plays_for, 1.0, fastest)
	puppet.first_sample = maxf(puppet.last_sample - plays_for * puppet.rate * GhostRecorder.SAMPLE_RATE, 0.0)
	puppet.material = wood
	puppet.strings_seen = STRINGS_SEEN if is_last else minf(STRINGS_SEEN, STRINGS_OF_ALL / sqrt(_many))
	puppet.modulate = tone_of_last if is_last else tone
	puppet.z_index = 1 if is_last else 0
	for row in range(int(puppet.first_sample), track.size()):
		if FigureState.has(track.figure_at(row), 0):
			_ground.tread(track.place_at(row), puppet.waits + (row - puppet.first_sample) / (puppet.rate * GhostRecorder.SAMPLE_RATE))
	puppets.append(puppet)


func _fit() -> void:
	var low := _ground.lowest()
	var box := Rect2(puppets[0].track.place_at(0), Vector2.ZERO)
	var deepest := low
	for puppet in puppets:
		if is_finite(low):
			_catch(puppet, low + CAUGHT)
		for row in range(int(puppet.first_sample), int(puppet.last_sample) + 1):
			box = box.expand(puppet.track.place_at(row))
		_acts_until = maxf(_acts_until, puppet.ends_at())
	deepest = maxf(box.end.y, low)
	box = box.grow_individual(16.0, OVER_HEAD, 16.0, 0.0)
	box.end.y = deepest
	var size := clampf(minf(boards.size.x / box.size.x, boards.size.y / box.size.y), smallest, 1.0)
	scale = Vector2.ONE * size
	position = Vector2(boards.get_center().x - box.get_center().x * size, boards.end.y - box.end.y * size)
	for puppet in puppets:
		puppet.ceiling = (boards.position.y - 400.0 - position.y) / size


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
		elif i % 2 == _turn or time < 0.05:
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
