class_name CreatureView
extends Node2D
## the one node a creature adds to its scene. it only looks at its host, nothing it does changes how that plays

const DEAD := &"DEAD"
## further than this in a tick it was put there (px)
const JUMP := 80.0
## seconds a dead body needs until it lies
const SETTLES := 2.0

@export var sheet: CreatureSheet
@export var moments: Moments

## what it stands on
var ground := TerrainProbe.DEFAULT_MASK
## it has no host, somebody else fills now and calls step()
var told := false
var now := CreatureInput.new()
var weights: Weights
var figure: CreatureFigure
var skin: CreatureSkin
var probe: TerrainProbe
var dice := RandomNumberGenerator.new()
var moment: Moment
var speed := Vector2.ZERO
var since := 0.0

var _host: Node2D
var _awake := false
var _stays := false
var _last := Vector2.ZERO
var _state := &""
var _from := PackedVector2Array()
var _want := PackedVector2Array()
var _wanted := 0.0
var _beat := 0.0


## what it needs to know of its host goes to now
func _sense() -> void:
	pass


## it shows up somewhere and stands there as if it always had
func _begin() -> void:
	pass


## the name its moments go by, the state unless the creature tells them apart further
func _mood() -> StringName:
	return now.state


func _state_changed(_was: StringName) -> void:
	pass


func _moment_changed() -> void:
	pass


## the goals of the weights are set, the creature turns them its way and adds what only it does
func _aim(_delta: float) -> void:
	pass


## the weights have moved: feet and all parts to their places
func _follow(_delta: float) -> void:
	pass


## how far through its cycle of steps it is
func _step_phase() -> float:
	return 0.0


func _ready() -> void:
	_host = get_parent() as Node2D
	if _host is CollisionObject2D:
		ground = (_host as CollisionObject2D).collision_mask
	set_physics_process(not told)
	# two beside each other differ, and so does one from itself after a respawn
	dice.seed = hash(get_path()) + Engine.get_physics_frames()
	weights = Weights.new(moments.springs, moments.feels)
	_want.resize(moments.springs.size())
	visibility_changed.connect(_show_figure)


func _physics_process(delta: float) -> void:
	if skin == null:
		live_in(CreatureSkin.of(_host))
	if is_instance_valid(_host):
		if not _awake and not skin.sees(_host.global_position):
			return
		_sense()
		if now.state == DEAD and not _stays:
			_stay_here()
	elif not now.on_floor:
		queue_free()
		return
	if not skin.sees(now.place):
		_awake = false
		return
	step(delta)
	if _stays and since > SETTLES:
		set_physics_process(false)


## for a recording, also while it sleeps
func report() -> CreatureInput:
	if not _awake and is_instance_valid(_host):
		_sense()
	return now


## a second body that is told what to know
func twin() -> CreatureView:
	var copy: CreatureView = get_script().new()
	copy.sheet = sheet
	copy.moments = moments
	copy.ground = ground
	copy.told = true
	return copy


func live_in(home: CreatureSkin) -> void:
	skin = home
	probe = TerrainProbe.new(skin.get_world_2d(), ground)
	figure = CreatureFigure.new(skin, sheet)
	figure.show(false)


func step(delta: float) -> void:
	if not _awake or now.place.distance_squared_to(_last) > JUMP * JUMP:
		_wake(delta)
	var before := speed
	speed = (now.place - _last) / delta
	_last = now.place
	since += delta
	_note_state()
	_pick()
	_wish(delta)
	_aim(delta)
	weights.step(speed - before, moment.haste, delta)
	if moment.still:
		weights.hush()
	_follow(delta)
	figure.light.step(sin(TAU * _beat), delta)


func rest() -> void:
	_awake = false


func _wake(delta: float) -> void:
	_awake = true
	_last = now.place
	speed = Vector2.ZERO
	_state = now.state
	since = 0.0
	moment = null
	_pick()
	_wanted = INF
	_wish(delta)
	_begin()
	_follow(delta)
	figure.cut()
	_show_figure()


func _show_figure() -> void:
	if figure != null:
		figure.show(is_visible_in_tree())


func _note_state() -> void:
	if now.state == _state:
		return
	var was := _state
	_state = now.state
	since = 0.0
	_state_changed(was)


func _pick() -> void:
	var found: Moment = null
	for each: Moment in moments.of(_mood()):
		if each.from <= now.progress:
			found = each
	if found == null or found == moment:
		return
	moment = found
	_from = _want.duplicate()
	_wanted = 0.0
	_moment_changed()


func _wish(delta: float) -> void:
	_wanted += delta
	var share := smoothstep(0.0, moment.takes, _wanted) if moment.takes > 0.0 else 1.0
	if moment.beat > 0.0:
		_beat = fposmod(_beat + moment.beat * delta, 1.0)
	var beat := TAU * (_beat if moment.beat > 0.0 else _step_phase() * -moment.beat)
	for i in moment.places.size():
		_want[i] = _from[i].lerp(moment.places[i], share)
		weights.goals[i] = _want[i] + Vector2(0.0, moment.swing[i].x * sin(beat - moment.swing[i].y))


## its host is freed soon, the body belongs to the place now and goes with the next respawn
func _stay_here() -> void:
	_stays = true
	# a checkpoint looks at every variable, a freed one breaks it
	_host.tree_exiting.connect(func() -> void: _host = null)
	reparent(skin)
	add_to_group(LevelManager.DEBRIS)
