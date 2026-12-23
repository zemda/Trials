class_name GiantHand
extends StoneLift
## An open hand of the giant, seen from the front. Behind his back it comes to the height he stands on, lifts him and closes.
## It stands in the tick he looks at its wrist.

## it goes for him where he stands on something else, or no longer
signal hunts(on: bool)

## whoever is stone and may be taken for him, the feet are its place
const BODIES := &"stone_body"
const LOOK := &"look"
const EYES := &"eyes"
const HOLE := &"hole"
const EDGE := &"edge"
## how far shut the fingers get where they must not shut
const JAMMED := 0.45
## px over the floor something may hang and is still taken
const GRASP := 40.0
## px over or under his feet up to which it goes for somebody else
const STOREY := 96.0
## px under his feet at which it grabs
const UNDER := 10.0
## s before it is shut in which he is gone behind the fingers
const GONE := 0.2

@export var arm: GiantArm
@export var fingers: Sprite2D
## from the middle of the floor to the joint in the cuff
@export var joint := Vector2(-112.0, 20.0)
@export_group("Speed")
## px per s with him, with what it has eaten, and empty
@export var lifts := 116.0
@export var feeds := 176.0
@export var comes := 256.0
## s until the fingers are shut over him, over nothing, and open again
@export var shuts_in := 2.0
@export var snaps_in := 0.12
@export var eats_in := 0.6
@export var opens_in := 0.35
## s until it is shut where it grabs
@export var grabs_in := 0.8
@export_group("Air")
## px over the head of whoever stands in its way
@export var keeps_off := 48.0
## height of the fist, one stands on it
@export var fist := 48.0

@export_group("Chain")
## of the plates that free it, comma separated. Till then it is a fist one can stand on
@export var channel := ""
@export_range(0.0, 3.0) var delay := 0.4
@export var chained_at: HandPlace
@export_group("")

## 0 open, 1 shut
var shut := 0.0
## something under him keeps the fingers apart
var propped := false

var _gaze: PlayerGaze
var _player: Player
var _place_now: HandPlace
var _chain: SwitchInput
var _chained := false
var _left := 0.0
var _look := 1.0
# after a death it waits where it is needed
var _starts := false
var _his_feet := Vector2.ZERO
var _places: Array[HandPlace] = []
var _bodies: Array[Node2D] = []
var _hole := 0.0
var _edge := 0.0
var _hunts := false
var _stones: Array[Sprite2D] = []

@onready var _fsm: FSM = $FSM
@onready var _fist_floor: CollisionShape2D = $Fist
@onready var _palm_floor: CollisionShape2D = $Top
@onready var _closing: SoundFuse = $Closing
@onready var _sound: SoundCue = $Sound


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	process_physics_priority = -20


func _ready() -> void:
	_gaze = PlayerGaze.of(self)
	_player = GameManager.get_player()
	_bodies.assign(get_tree().get_nodes_in_group(BODIES))
	_stones.assign(arm.find_children("*", "Sprite2D").filter(func(part: Sprite2D) -> bool: return part.material != null))
	_places.assign(get_parent().find_children("*", "HandPlace"))
	_fsm.set_host(self)
	if channel != "":
		_chain = SwitchInput.new(self)
		_chain.channel = channel
		_chain.all = true
	reset()


func _physics_process(delta: float) -> void:
	if _chained:
		_look = 1.0 if _gaze.sees(wrist_point()) else maxf(_look - delta / PlayerGaze.HOLDS, 0.0)
		_left = _left - delta if _chain.wanted() else delay
		_chained = _left > 0.0
		if not _chained:
			_fsm.change_state_to_default()
		return
	var body := _player.body_rect()
	# who falls is fetched
	if _player.is_on_floor() or body.end.y > _his_feet.y:
		_his_feet = Vector2(body.get_center().x, body.end.y)
	var place := _place_for(body.get_center())
	if _starts and _player.is_on_floor() and not _player.is_dead:
		_starts = false
		if place != null:
			_hang(place)
	if place == null:
		if _place_now != null:
			_place_now = null
			halt()
			arm.crumble(0.0)
			_hunt(false)
		return
	if place != _place_now and _is_out_of_sight(global_position) and _is_out_of_sight(place.global_position):
		_hang(place)
	_place_now = place
	_look = 1.0 if _gaze.sees(wrist_point()) else maxf(_look - delta / PlayerGaze.HOLDS, 0.0)
	var was := shut
	var from := _home
	if _look > 0.0:
		halt()
	else:
		_home = _home.move_toward(_home_at(place), comes * delta)
		_fsm.step(delta)
		arm.follow(self, delta)
		_show_fingers()
	_hunt(place.grabs and _look == 0.0 and shut < 1.0)
	_closing.burn(shut, _shuts_in())
	arm.crumble(maxf(absf(pace), _home.distance_to(from) / delta) if was == shut else lifts)


func _process(delta: float) -> void:
	var is_over_him := shut > 0.3 and shut < 1.0 - GONE / _shuts_in() and holds_him() and not is_on_fist()
	_hole = move_toward(_hole, float(is_over_him), delta / GONE)
	_edge = move_toward(_edge, float(_hunts), delta / GONE)
	fingers.set_instance_shader_parameter(HOLE, _hole)
	fingers.set_instance_shader_parameter(EDGE, _edge)
	for stone in _stones:
		stone.set_instance_shader_parameter(LOOK, _look)
		stone.set_instance_shader_parameter(EYES, _gaze.eyes())


func place_now() -> HandPlace:
	return _place_now


func go(to: float, fastest: float, delta: float) -> void:
	climb(to, fastest, delta, _player)


## the height of the floor under the nearer of him and those who may be him, but never onto his head
func wanted() -> float:
	var floor_y := _his_feet.y if prey() != null else _nearest_feet().y
	var line := floor_line()
	var body := _player.body_rect()
	if _place_now.grabs:
		floor_y = _his_feet.y + UNDER
	elif body.position.x < line.end.x and body.end.x > line.position.x and body.end.y > line.position.y + 8.0:
		floor_y = minf(floor_y, _his_feet.y - body.size.y - keeps_off)
	return clampf(_place_now.global_position.y - floor_y, -_place_now.drop, _place_now.rise)


func is_there() -> bool:
	return _home.is_equal_approx(_home_at(_place_now)) and absf(wanted() - height) < UNDER * 0.5


func holds_him() -> bool:
	return holds(_player)


## what lies in it instead of him
func prey() -> Node2D:
	for body in _bodies:
		if body.visible and over_floor(body.global_position, GRASP):
			return body
	return null


## who hung in the air goes with it from now on
func seize(body: Node2D) -> void:
	if body is StoneBody:
		(body as StoneBody).stand_on(global_position.y)


func throw_away() -> void:
	var body := prey()
	if body is StoneBody:
		(body as StoneBody).crumble()


## who is stone and lies in the other hand stays there
func pass_by(on: bool) -> void:
	for body: PhysicsBody2D in _bodies:
		if on:
			body.add_collision_exception_with(self)
		else:
			body.remove_collision_exception_with(self)


func close(by: float) -> void:
	var was := shut
	shut = minf(shut + by, 1.0 if _place_now.shuts else JAMMED)
	if shut == 1.0 and was < 1.0:
		_sound.say(&"fist")


func open(by: float) -> void:
	shut = maxf(shut - by, 0.0)


## the fist is stone all through, on its top one can stand
func clench(on: bool) -> void:
	# a death by a hazard gets here in the middle of a physics query
	_fist_floor.set_deferred(&"disabled", not on)
	_palm_floor.set_deferred(&"disabled", on and prey() == null)
	var inside := Rect2(floor_line().position - Vector2(0.0, fist), Vector2(size.x, fist))
	# the tips are thin, who is half off them gets away
	if on and inside.grow_individual(-12.0, -2.0, -12.0, -2.0).intersects(_player.body_rect()):
		_player.die()


func is_on_fist() -> bool:
	return holds_him() and _player.body_rect().end.y < global_position.y - fist + 4.0


func floor_line() -> Rect2:
	return Rect2(global_position - Vector2(size.x * 0.5, 0.0), Vector2(size.x, 0.0))


func top() -> float:
	return global_position.y - (0.0 if _fist_floor.disabled else fist)


func wrist() -> Vector2:
	return Vector2(position.x, _home.y - _shown) + joint


## what he has to look at to stop it, just beside its floor
func wrist_point() -> Vector2:
	return to_global(Vector2(-size.x * 0.5 - 8.0, 0.0))


func reset() -> void:
	shut = 0.0
	propped = false
	_hunt(false)
	_look = 1.0
	_place_now = null
	_chained = _chain != null and not _chain.snapshot()
	_left = delay
	_home = _home_at(chained_at if _chained else _places[0])
	_his_feet = global_position
	_fsm.change_state_to_default()
	if _chained:
		shut = 1.0
		_fsm.change_state($FSM/State_Fist as FSMState)
	_settle()
	_starts = not _chained


func _hunt(on: bool) -> void:
	if on != _hunts:
		_hunts = on
		hunts.emit(on)


func _shuts_in() -> float:
	return grabs_in if _place_now != null and _place_now.grabs else shuts_in


func _hang(place: HandPlace) -> void:
	_home = _home_at(place)
	_settle(-place.hangs)


func _is_out_of_sight(point: Vector2) -> bool:
	var reach := size.x * 0.5
	return not DepthPlane.view_rect(get_viewport()).grow(reach).has_point(point)


func _settle(at := 0.0) -> void:
	super.reset()
	height = at
	_place()
	halt()
	reset_physics_interpolation()
	arm.settle(self)
	_show_fingers()


func _place_for(point: Vector2) -> HandPlace:
	for place in _places:
		if place.serves(_his_feet if place.grabs else point):
			return place
	return null


func _home_at(place: HandPlace) -> Vector2:
	return (get_parent() as Node2D).to_local(place.global_position)


func _nearest_feet() -> Vector2:
	var nearest := _his_feet
	for body in _bodies:
		var is_near := absf(body.global_position.y - _his_feet.y) < STOREY and _place_now.serves(body.global_position)
		if body.visible and is_near and body.global_position.distance_squared_to(global_position) < nearest.distance_squared_to(global_position):
			nearest = body.global_position
	return nearest


func _show_fingers() -> void:
	fingers.frame = floori(shut * (fingers.hframes * fingers.vframes - 1) + 0.01)
