class_name WeaverFight
extends Node2D
## He ties her up with his own flights. It stands on the floor under her, and every knot is a flag.

signal stage_began(stage: WeaverStage)

const TILE := 16.0
## pixels from where he came back that count as a step
const STEP := 4.0

## how she hangs without a knot, with one and so on, the last with all of them
@export var stages: Array[WeaverStage] = []
@export var spool: ThreadSpool
## tiles of a thread that have to lie in her
@export var catches := 5.0
## tiles from the door it falls shut at
@export var shuts_at := 4.0
## tiles over the floor the cloth lifts him to
@export var climbs := 60.0
## tiles from the middle of the floor, she comes once he is that near
@export var wakes_at := Vector2(26.0, 30.0)
## seconds after a key that moved him nowhere, at a knot she waits for his step
@export var waits := 4.0

## where the threads that hold her were tied, two ends each
@export_storage var _knots := PackedVector2Array()

var _fresh := true
var _last: ThreadLine
var _hung_at := 0.0
var _player: Player
## where he stood when she began to wait
var _stood := Vector2.INF
var _waited := 0.0

@onready var weaver: Weaver = $Weaver
@onready var beat: LoomBeat = $Beat
@onready var flag: Checkpoint = $Flag
@onready var door: WeaverDoor = $Door
@onready var lift: LoomLift = $Lift
@onready var lamps: WeaverLamps = $Lamps
## it closes the way up until the cloth comes
@onready var _roof: StaticBody2D = $Roof


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	_player = GameManager.get_player()
	lift.climbs = climbs
	spool.laid.connect(_on_laid)
	weaver.pulled.connect(_on_pulled)
	weaver.landed.connect(_on_landed)
	_place()


func reset() -> void:
	_move_flag()
	_place()


func knots() -> int:
	return _knots.size() >> 1


## he comes back on the side away from where he is
func _move_flag() -> void:
	var stage := stages[knots()]
	var side := 1.0 if _player.global_position.x < global_position.x else -1.0
	flag.position = Vector2(side * stage.back_from, -stage.back_at - 0.5) * TILE


## the shuttle belongs to somebody else and asks here
func shuttle_flies_on(clack: int) -> bool:
	return beat.runs and weaver.falls_on(clack, weaver.stage.shuttle_on)


func is_over() -> bool:
	return knots() >= stages.size() - 1


func _physics_process(delta: float) -> void:
	if not _player.is_node_ready():
		return
	if _fresh:
		if _is_near() and _may_begin(delta):
			_begin()
		return
	weaver.bonds.feel(spool.newest())
	if not door.is_shut and _comes_across_her():
		door.shut()
	if weaver.height != _hung_at:
		_hung_at = weaver.height
		_tear()
	if is_over() and _last != null and _last.way != ThreadLine.Way.TIED:
		_last = null
		weaver.fall()


## a thread between them ties her, as she will hang
func would_tie(from: Vector2, to: Vector2) -> bool:
	return weaver.catches(from, to, weaver.box(weaver.stage.height * TILE)) >= catches * TILE


## he is about to be at the door, with a thread in her
func _comes_across_her() -> bool:
	if door.global_position.distance_to(_player.global_position) > shuts_at * TILE:
		return false
	var line := spool.newest()
	return line != null and line.way == ThreadLine.Way.LOOSE and line.holds and _holds_her(line)


func _holds_her(line: ThreadLine) -> bool:
	return weaver.catches(line.left, line.right) >= catches * TILE


func _is_near() -> bool:
	var him := to_local(_player.global_position).abs() / TILE
	return him.x < wakes_at.x and him.y < wakes_at.y


## nothing ever hurts him at a flag while he stands
func _may_begin(delta: float) -> bool:
	if knots() == 0 or is_over():
		return true
	if _stood == Vector2.INF:
		_stood = _player.global_position
	var held := Input.is_anything_pressed() and not Input.is_action_pressed(RestartInput.ACTION)
	if _waited > 0.0 or held:
		_waited += delta
	var gone := _player.global_position - _stood
	# he may still be settling down onto the flag
	return absf(gone.x) > STEP or gone.y < -STEP or _waited > waits


func _place() -> void:
	_fresh = true
	_stood = Vector2.INF
	_waited = 0.0
	_last = null
	lift.put_away()
	_open_roof(false)
	door.put(knots() > 0)
	lamps.put_out()
	weaver.bonds.put(_knots)
	beat.stop(is_over())
	if knots() == 0:
		weaver.wait_above()
	elif not is_over():
		weaver.hang(stages[knots()], knots(), 0)


func _begin() -> void:
	var stage := stages[knots()]
	if knots() == 0:
		weaver.come(stage)
	elif is_over():
		_last = spool.lay(_knots[-2], _knots[-1])
		# his old ones still roll up
		if _last == null:
			return
		_last.stays = true
		weaver.hang_in(_last, knots())
	else:
		beat.start()
		_run(0)
	_fresh = false
	stage_began.emit(stage)


func _run(from_clack: int) -> void:
	weaver.bar_from = from_clack
	beat.shifts_from = from_clack + 1 if stages[knots()].floor_shifts else 0


func _on_laid(line: ThreadLine) -> void:
	if is_over() or _fresh:
		return
	if not _holds_her(line):
		if weaver.passed_by(line):
			weaver.shrug.throw_off(line)
		return
	weaver.bonds.tie(line.left, line.right)
	_knots.append(line.left)
	_knots.append(line.right)
	door.shut()
	_move_flag()
	flag.take()
	var way := (line.right - line.left).normalized()
	weaver.be_struck(way.orthogonal() * 260.0)
	if is_over():
		_last = line
		_last.stays = true
		beat.stop(true)
		weaver.spend(_last, knots())
	else:
		spool.give_away(line)
		line.roll_up()
		line.hide()
		weaver.sag(stages[knots()], knots())
		if beat.runs:
			_run(beat.count + 2)
	stage_began.emit(stages[knots()])


func _on_pulled() -> void:
	beat.start()
	_run(0)


func _on_landed() -> void:
	_open_roof(true)
	lift.weave(weaver)


func _open_roof(on: bool) -> void:
	_roof.visible = not on
	_roof.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT


## what she moves through does not hold
func _tear() -> void:
	var lines := spool.lines()
	for i in range(lines.size() - 1, -1, -1):
		if i < lines.size() and lines[i] != _last and _holds_her(lines[i]):
			lines[i].sever()
