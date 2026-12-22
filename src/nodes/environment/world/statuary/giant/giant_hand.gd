class_name GiantHand
extends StoneLift
## An open hand of the giant, seen from the front. Behind his back it comes to the height he stands on, lifts him and closes.
## It stands in the tick he looks at its wrist.

## whoever is stone and may be taken for him, the feet are its place
const BODIES := &"stone_body"
const LOOK := &"look"
const EYES := &"eyes"
const VEIL := &"veil"
## s behind his back before it stirs
const STIRS := 0.25
## how far shut the fingers get where they must not shut
const JAMMED := 0.45
## px over the floor something may hang and is still taken
const GRASP := 40.0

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
@export var opens_in := 0.35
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

## how much of the fingers is left to see once he is behind them
@export_range(0.0, 1.0) var veil := 0.62

## 0 open, 1 shut
var shut := 0.0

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
var _veil := 1.0
var _stones: Array[Sprite2D] = []

@onready var _fsm: FSM = $FSM
@onready var _fist_floor: CollisionShape2D = $Fist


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
		_look = 1.0 if _gaze.sees(wrist_point()) else maxf(_look - delta / STIRS, 0.0)
		_left = _left - delta if _chain.wanted() else delay
		_chained = _left > 0.0
		return
	var body := _player.body_rect()
	# who falls is fetched
	if _player.is_on_floor() or body.end.y > _his_feet.y:
		_his_feet = Vector2(body.get_center().x, body.end.y)
	var place := _place_for(body.get_center())
	if _starts and _player.is_on_floor() and not _player.is_dead:
		_starts = false
		if place != null:
			_home = _home_at(place)
			_settle()
	if place == null:
		if _place_now != null:
			_place_now = null
			halt()
			arm.crumble(0.0)
		return
	_place_now = place
	_look = 1.0 if _gaze.sees(wrist_point()) else maxf(_look - delta / STIRS, 0.0)
	var was := shut
	if _look > 0.0:
		halt()
	else:
		_home = _home.move_toward(_home_at(place), comes * delta)
		_fsm.step(delta)
		arm.follow(self, delta)
		_show_fingers()
	arm.crumble(pace if was == shut else lifts)


func _process(delta: float) -> void:
	_veil = move_toward(_veil, veil if shut > 0.3 and holds_him() and not is_on_fist() else 1.0, delta * 3.0)
	fingers.set_instance_shader_parameter(VEIL, _veil)
	for stone in _stones:
		stone.set_instance_shader_parameter(LOOK, _look)
		stone.set_instance_shader_parameter(EYES, _gaze.eyes())


func place_now() -> HandPlace:
	return _place_now


func go(to: float, fastest: float, delta: float) -> void:
	climb(to, fastest, delta, _player)


## the height of the floor under the nearer of him and those who may be him, but never onto his head
func wanted() -> float:
	var floor_y := _nearest_feet().y
	var line := floor_line()
	var body := _player.body_rect()
	if body.position.x < line.end.x and body.end.x > line.position.x and body.end.y > line.position.y + 8.0:
		floor_y = minf(floor_y, _his_feet.y - body.size.y - keeps_off)
	return clampf(_place_now.global_position.y - floor_y, -_place_now.drop, _place_now.rise)


func holds_him() -> bool:
	return holds(_player)


## what lies in it instead of him
func prey() -> Node2D:
	for body in _bodies:
		if body.visible and over_floor(body.global_position, GRASP):
			return body
	return null


func close(by: float) -> void:
	shut = minf(shut + by, 1.0 if _place_now.shuts else JAMMED)


func open(by: float) -> void:
	shut = maxf(shut - by, 0.0)


## the fist is stone all through, on its top one can stand
func clench(on: bool) -> void:
	_fist_floor.disabled = not on
	var inside := Rect2(floor_line().position - Vector2(0.0, fist), Vector2(size.x, fist))
	# the tips are thin, who is half off them gets away
	if on and inside.grow_individual(-12.0, -2.0, -12.0, -2.0).intersects(_player.body_rect()):
		_player.die()


func is_on_fist() -> bool:
	return holds_him() and _player.body_rect().end.y < global_position.y - fist + 4.0


func floor_line() -> Rect2:
	return Rect2(global_position - Vector2(size.x * 0.5, 0.0), Vector2(size.x, 0.0))


func wrist() -> Vector2:
	return Vector2(position.x, _home.y - _shown) + joint


## what he has to look at to stop it, just beside its floor
func wrist_point() -> Vector2:
	return to_global(Vector2(-size.x * 0.5 - 8.0, 0.0))


func reset() -> void:
	shut = 0.0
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


func _settle() -> void:
	super.reset()
	arm.settle(self)
	_show_fingers()


func _place_for(point: Vector2) -> HandPlace:
	for place in _places:
		if place.serves(point):
			return place
	return null


func _home_at(place: HandPlace) -> Vector2:
	return (get_parent() as Node2D).to_local(place.global_position)


func _nearest_feet() -> Vector2:
	var nearest := _his_feet
	for body in _bodies:
		if body.visible and body.global_position.distance_squared_to(global_position) < nearest.distance_squared_to(global_position):
			nearest = body.global_position
	return nearest


func _show_fingers() -> void:
	fingers.frame = floori(shut * (fingers.hframes * fingers.vframes - 1) + 0.01)
