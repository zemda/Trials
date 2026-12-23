class_name Weaver
extends Node2D
## She hangs over the middle of the room, her origin is the floor under her. Nothing hurts her, only threads hold her.

# her states send them
@warning_ignore("unused_signal")
signal pulled
@warning_ignore("unused_signal")
signal landed

const TILE := 16.0
## tiles round her box that her tied legs cover
const LEGS_COVER := Vector2(2.5, 2.0)

## in tiles
@export var size := Vector2(8.0, 6.0)
## tiles on every side of her that do not throw him
@export var forgives := 1.0
## px/s he is thrown aside and down with
@export var throws := Vector2(120.0, 330.0)
## px from her middle, where her line comes out
@export var spins_at := Vector2(0.0, -62.0)
## tiles over the floor she comes from
@export var above := 34.0
## tiles per second
@export var pace := 14.0
@export var beat: LoomBeat

@export_group("Stab")
## seconds its tip stands white over the spot
@export var warning := 0.6
## seconds before that it follows him
@export var hunts := 0.42
## tiles the tip waits over the ground, and goes into it
@export var over := 5.5
@export var deep := 1.5
@export var wide := 1.5

var stage: WeaverStage
## px over the floor, what he and his threads meet
var height := 0.0
## the clack its bar begins with
var bar_from := 0
var harmless := false
## in this tick
var threw := false
var legs: Array[WeaverLeg] = []

## the leg that stabs, and where
var striker: WeaverLeg
var spot := Vector2.ZERO

var _bound := 0
var _touched := false
var _middle := RigSpringVector.new(2.6, 0.55)
var _turn := RigSpring.new(1.6, 0.4)
var _player: Player

@onready var fsm: FSM = $FSM
@onready var body: WeaverBody = $Body
@onready var bonds: WeaverBonds = $Body/Bonds
@onready var fray: WeaverFray = $Fray
@onready var blow: WeaverBlow = $Blow
@onready var shrug: WeaverShrug = $Shrug
@onready var _line: Line2D = $Line
@onready var cue: SoundCue = $Body/Cue


func _ready() -> void:
	add_to_group(LevelManager.STANDS_STILL)
	_player = GameManager.get_player()
	legs.assign($Legs.get_children())
	fsm.set_host(self)


## she is not there yet
func wait_above() -> void:
	fsm.change_state_to(fsm.states["AWAY"])
	stand(0)
	height = above * TILE
	for leg in legs:
		leg.tuck()
	_settle()
	rest()


func come(first: WeaverStage) -> void:
	stage = first
	visible = true
	set_physics_process(true)
	fsm.change_state_to(fsm.states["COMES"])


## as if she had hung there for long, with that many knots
func hang(at: WeaverStage, knots: int, from_clack: int) -> void:
	fsm.change_state_to(fsm.states["HANGS"])
	stage = at
	bar_from = from_clack
	height = at.height * TILE
	stand(knots)
	_settle()


## a thread pulls tight round her
func sag(to: WeaverStage, knots: int) -> void:
	stage = to
	bar_from = -1
	_bind(knots)
	fsm.change_state_to(fsm.states["SAGS"])


## all of her hangs in that one from now on
func spend(last: ThreadLine, knots: int) -> void:
	fsm.change_state_to(fsm.states["SPENT"])
	harmless = true
	height = global_position.y - (last.left.y + last.right.y) * 0.5
	fray.put_on(last)
	shrug.let_go()
	_bind(knots)


## as if she had hung in it for long
func hang_in(last: ThreadLine, knots: int) -> void:
	stand(knots)
	spend(last, knots)
	_settle()


func be_struck(push: Vector2) -> void:
	_middle.velocity += push
	_turn.velocity += push.x * 0.01
	body.jolt(push.x * 0.006)
	cue.say(&"bound")
	_player.camera.shake(4.0, 0.3)


## nobody sees her
func rest() -> void:
	visible = false
	set_physics_process(false)


## what is left of her when the cloth rolls back
func fade(delta: float) -> void:
	modulate.a = move_toward(modulate.a, 0.0, 4.0 * delta)
	if modulate.a == 0.0:
		rest()


func fall() -> void:
	fsm.change_state_to(fsm.states["FALLS"])


func stand(knots: int) -> void:
	visible = true
	set_physics_process(true)
	modulate.a = 1.0
	harmless = false
	shrug.let_go()
	threw = false
	_touched = false
	_bound = 0
	for leg in legs:
		leg.free_from_her()
		leg.put(leg.home())
	_bind(knots)


## over the floor, in px
func box(middle_at := height) -> Rect2:
	return _box_of(size, middle_at)


## whether one would not see that place, as she will hang
func hides(at: Vector2) -> bool:
	var more := LEGS_COVER * TILE
	return box(stage.height * TILE).grow_individual(more.x, more.y, more.x, more.y).has_point(to_global(at))


## the piece of a thread that lies in her, as shares of it from 0 to 1. There is none when the second is not the larger one, a thread along her edge only touches her
func piece_in(from: Vector2, to: Vector2, her := box()) -> Vector2:
	var way := to - from
	var piece := Vector2(0.0, 1.0)
	for axis in 2:
		if absf(way[axis]) < 0.01:
			if from[axis] <= her.position[axis] + 1.0 or from[axis] >= her.end[axis] - 1.0:
				return Vector2.ZERO
			continue
		var one := (her.position[axis] - from[axis]) / way[axis]
		var two := (her.end[axis] - from[axis]) / way[axis]
		piece = Vector2(maxf(piece.x, minf(one, two)), minf(piece.y, maxf(one, two)))
	return piece


## px of it
func catches(from: Vector2, to: Vector2, her := box()) -> float:
	var piece := piece_in(from, to, her)
	return maxf(piece.y - piece.x, 0.0) * from.distance_to(to)


func passed_by(line: ThreadLine) -> bool:
	var her := box()
	return line.left.x < her.position.x and line.right.x > her.end.x


## whether that clack is one of those in her bar
func falls_on(clack: int, places: PackedInt32Array) -> bool:
	return bar_from >= 0 and clack >= bar_from and (clack - bar_from) % stage.bar in places


func stabs_on(clack: int) -> bool:
	return falls_on(clack, stage.stabs_on)


## seconds until a leg comes down, INF when none will
func next_stab() -> float:
	for ahead in 2:
		if stabs_on(beat.count + 1 + ahead):
			return beat.until(beat.count + 1 + ahead)
	return INF


func rise(delta: float) -> void:
	var goal := stage.up_to if falls_on(beat.count, stage.up_on) else stage.height
	height = move_toward(height, goal * TILE, pace * TILE * delta)


## a free leg to reach a spot with, another one than the last if there is one
func nearest_leg(there: Vector2, last: WeaverLeg = null) -> WeaverLeg:
	var found: WeaverLeg = null
	var best := INF
	for leg in legs:
		if leg.is_bound() or leg == shrug.leg or leg == last:
			continue
		# one from the other side would have to go through her
		var far := leg.home().distance_to(there) + (0.0 if signf(leg.hip.x) == signf(there.x) else 400.0)
		if far < best:
			best = far
			found = leg
	return found if found != null or last == null else nearest_leg(there)


func shudder(strength: float) -> void:
	_middle.velocity += Vector2(0.0, strength)


func middle() -> Vector2:
	return _middle.value


func _physics_process(delta: float) -> void:
	if not _player.is_node_ready():
		return
	fsm.step(delta)
	_middle.step(Vector2(0.0, -height), delta)
	_turn.step(0.0, delta)
	_pose(delta)
	_throw_him()


func _throw_him() -> void:
	var touches := not harmless and not _player.is_dead and _box_of(size - Vector2.ONE * 2.0 * forgives).intersects(_player.body_rect())
	threw = touches and not _touched
	if threw:
		var side := signf(_player.global_position.x - global_position.x)
		var push := WeaverThrow.onto_the_floor(_player, self, throws.y)
		_player.launch(Vector2(side * throws.x, throws.y))
		if push != Vector2.ZERO:
			_player.velocity = push
		shudder(60.0)
	_touched = touches


func _pose(delta: float) -> void:
	body.position = _middle.value
	body.rotation = _turn.value
	body.tick(to_local(_player.global_position) - _middle.value, _middle.velocity, fsm.current_state, delta)
	_line.visible = not harmless
	_line.set_point_position(1, _middle.value + spins_at.rotated(_turn.value))
	for leg in legs:
		leg.tick(_middle.value, _turn.value, delta)


func _settle() -> void:
	_middle.snap(Vector2(0.0, -height))
	_turn.snap(0.0)
	for leg in legs:
		leg.settle(_middle.value)
	body.position = _middle.value
	body.settle(fsm.current_state)
	reset_physics_interpolation()


## two legs for every knot, in the order they hang there
func _bind(knots: int) -> void:
	while _bound < mini(knots * 2, legs.size()):
		legs[_bound].bind()
		_bound += 1


func _box_of(tiles: Vector2, middle_at := height) -> Rect2:
	return Rect2(global_position + Vector2(0.0, -middle_at) - tiles * TILE * 0.5, tiles * TILE)
