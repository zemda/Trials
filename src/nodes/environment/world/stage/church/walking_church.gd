class_name WalkingChurch
extends Node2D
## A bell chapel to be worn. Its own legs carry whoever stands in it, it tolls as it goes and its strings end in a hand.

signal tolled
## it has come down on him
signal put_on

const BED := HousePainter.BED
const HERE := 12.0
# the body and the front, on the play plane and behind it
const HERE_Z := Vector2i(-1, 2)
const BEHIND_Z := Vector2i(-4, -3)
const FOLLOWS := 16.0
const SAG := 1.6
const STAMP := Vector2(26.0, 48.0)
const THUD := 190.0
const CALM := 2.4
const PUSH := 3.4
## steps of its four feet from one toll to the next
const STEPS := 4
const TOLLS_AFTER := 0.8
const STANDS := 20.0
const SWAY := Vector2(3.0, 1.3)
# dB for each px behind the play plane
const QUIETER := 0.03
# px, they trot after it before it is over them
const AHEAD := 420.0
# px/s2 and s the hand goes up with when it has lost the church
const PULLS := 6000.0
const GONE_AFTER := 0.4
# share of a leg that hangs down
const DANGLES := 0.45

## dB of the toll before the distance takes from it
@export_range(-24.0, 6.0, 0.5) var toll_db := -6.0
@export var build: HouseBuild
@export var stage: TakeStage
@export var puppet: TakePuppet
## the ones that stand round it, put back with it
@export var houses: Array[WalkingHouse] = []
## between these x there is water under it, everywhere else the path
@export var bog := Vector2.ZERO
@export var water := 0.0
## the floor over the water, it holds only him who wears the church
@export var rails: CollisionObject2D
## px along the way the houses hear it, as it goes and while it stands or hangs
@export var reach := Vector2(320.0, 1200.0)
## px over the path it waits for him
@export var waits_over := 26.0
@export var slips_on_within := 9.0
@export var stamp_in_water: AudioStream
@export var stamp_on_wood: AudioStream

# x along the way, y behind the play plane
var at := Vector2.ZERO
var velocity := Vector2.ZERO
var gait: HouseGait
var is_worn := false
## neither away nor boards
var is_here := true

# x of the houses before the stage has turned
var _homes: Dictionary[WalkingHouse, float] = {}

var _cross := Vector2.ZERO
var _over := 0.0
var _steps := 0
var _since_toll := 0.0
var _flare := 0.0
var _time := 0.0
var _next_wave := 0
var _was_standing := false
var _is_boards := false
var _let_go := 0.0
var _sink := RigSpring.new(2.1, 0.4)
var _bell := RigSpring.new(1.45, 0.1)
var _pose := HousePose.new()
var _front_pose := ChurchPose.new()
var _hand_pose := ChurchPose.new()

@onready var _figure: HouseFigure = $Figure
@onready var _front: ChurchFront = $Front
@onready var _hand: ChurchHand = $Hand
@onready var _waves: Array[BellWave] = [$Wave, $Wave2]
@onready var _toll_sound: AudioStreamPlayer2D = $Toll
@onready var _stamp_sound: AudioStreamPlayer2D = $Stamp
@onready var _player: Player = GameManager.get_player()


func _ready() -> void:
	# after him and the puppet
	process_physics_priority = 20
	add_to_group(LevelManager.RESETS)
	gait = HouseGait.new(build.hips + build.spread, build.depth)
	gait.ground = _ground_at
	gait.foot_down.connect(_on_foot_down)
	_figure.build_as(build, water)
	_front.water = water
	stage.began.connect(_put_back)
	reset()


func reset() -> void:
	_take_off()
	_is_boards = false
	velocity = Vector2.ZERO
	_steps = 0
	_sink.snap(0.0)
	for wave in _waves:
		wave.reset()
	_appear(Vector2(global_position.x, 0.0), global_position + puppet.figure.hangs_from + Vector2.UP * waits_over)


# wherever it hung or stood before is forgotten
func _appear(to: Vector2, cross: Vector2) -> void:
	at = to
	_cross = cross
	_over = global_position.y - (cross.y - puppet.figure.hangs_from.y)
	_since_toll = 0.0
	_was_standing = false
	gait.plant(at)
	gait.dangle(at, _hanging_feet(), 100.0)
	for view: TickView in [_figure, _front, _hand]:
		view.restart()


## how much light comes out of its door
func brightness() -> float:
	return 0.6 + 0.7 * _flare if is_here else 0.0


func is_standing() -> bool:
	return velocity.length() < STANDS


## nothing is left of it until his old self comes again
func burst() -> void:
	_is_boards = is_worn
	_take_off()
	is_here = false


# nobody sees it, the light is out
func _put_back() -> void:
	reset()
	for house in houses:
		var home: float = _homes.get_or_add(house, house.at.x)
		house.settle(2.0 * puppet.middle - home if puppet.knows_a_take() else home)


func _physics_process(delta: float) -> void:
	_time += delta
	var was_here := is_here
	is_here = not _is_boards and (not puppet.knows_a_take() or puppet.figure.visible)
	_figure.visible = is_here
	_front.visible = is_here
	if not is_here:
		_pull_up(delta)
		return
	_let_go = 0.0
	_hand.visible = true
	if not was_here and puppet.is_held:
		_appear(Vector2(puppet.figure.cross.x, puppet.behind), puppet.figure.cross)
	if not puppet.knows_a_take():
		_with_him(delta)
	elif puppet.is_held:
		_hang(Vector2(puppet.figure.cross.x, puppet.behind), puppet.figure.cross, delta)
	else:
		_go(Vector2(puppet.global_position.x, puppet.behind), puppet.figure.cross, delta)
	_sink.step(SAG * gait.in_the_air(), delta)
	_bell.step(0.0, delta)
	_flare *= exp(-CALM * delta)
	_show()


# nothing hangs from the hand any more
func _pull_up(delta: float) -> void:
	_let_go += delta
	_hand.visible = _let_go < GONE_AFTER
	_cross.y -= PULLS * _let_go * delta
	_hand_pose.at = at
	_hand_pose.cross = _cross
	_hand_pose = _hand.capture(_hand_pose)


func _with_him(delta: float) -> void:
	if is_worn:
		var over_him := _player.global_position + puppet.figure.hangs_from
		_go(Vector2(_player.global_position.x, 0.0), _cross.lerp(over_him, 1.0 - exp(-FOLLOWS * delta)), delta)
		return
	var sway := Vector2(sin(_time * SWAY.y) * SWAY.x, 0.0)
	_hang(Vector2(global_position.x + sway.x, 0.0), global_position + puppet.figure.hangs_from + Vector2.UP * waits_over + sway, delta)
	if _player.is_on_floor() and absf(_player.global_position.x - at.x) < slips_on_within and absf(_player.global_position.y - global_position.y) < 8.0:
		_slip_on()


func _slip_on() -> void:
	is_worn = true
	_player.abilities.is_laden = true
	_hold_him(true)
	put_on.emit()


func _take_off() -> void:
	if is_worn:
		_player.abilities.is_laden = false
	is_worn = false
	_hold_him(false)


func _hold_him(on: bool) -> void:
	for shape: CollisionShape2D in rails.find_children("*", "CollisionShape2D"):
		shape.set_deferred(&"disabled", not on)


## on its own feet
func _go(to: Vector2, cross: Vector2, delta: float) -> void:
	velocity = (to - at) / delta if _was_standing else Vector2.ZERO
	at = to
	_cross = cross
	if not _was_standing:
		_was_standing = true
		_sink.velocity += THUD
		gait.plant(at)
		_toll()
	_over = 0.0
	gait.step(at, velocity.limit_length(400.0), delta)
	_since_toll += delta
	if _since_toll > TOLLS_AFTER and is_standing():
		_toll()


## in the hand, its feet have nothing to stand on
func _hang(to: Vector2, cross: Vector2, delta: float) -> void:
	var moved := to - at
	velocity = moved / delta
	at = to
	_cross = cross
	_was_standing = false
	_over = global_position.y - (cross.y - puppet.figure.hangs_from.y)
	gait.dangle(at, _hanging_feet(), delta)
	_since_toll += delta
	if _since_toll > TOLLS_AFTER and absf(velocity.x) > 40.0:
		_toll()


func _hanging_feet() -> float:
	return maxf(build.stands + _over - (build.upper + build.lower) * DANGLES, _ground_at(at))


func _ground_at(place: Vector2) -> float:
	return 0.0 if place.x > bog.x and place.x < bog.y else water - global_position.y + BED


func _on_foot_down(_foot: HouseFoot) -> void:
	_sink.velocity += lerpf(STAMP.x, STAMP.y, clampf(velocity.length() / 220.0, 0.0, 1.0))
	_steps += 1
	if _steps % 2 == 0:
		_sound(_stamp_sound, stamp_in_water if _ground_at(at) == 0.0 else stamp_on_wood, global_position.y, -7.0)
	if _steps % STEPS == 0:
		_toll()


func _toll() -> void:
	_since_toll = 0.0
	_flare = 1.0
	_bell.velocity += PUSH * (1.0 if velocity.x >= 0.0 else -1.0)
	var wave := _waves[_next_wave]
	_next_wave = (_next_wave + 1) % _waves.size()
	wave.global_position = Vector2(at.x, global_position.y - _over - 78.0)
	wave.row = at.y
	var goes := velocity.length() > STANDS
	wave.ring(reach.x if _was_standing and goes else reach.y, true, null, Vector2.ZERO, 0.0 if _was_standing or not goes else signf(velocity.x) * AHEAD)
	_sound(_toll_sound, _toll_sound.stream, wave.global_position.y, toll_db)
	tolled.emit()


func _sound(from: AudioStreamPlayer2D, what: AudioStream, y: float, loud: float) -> void:
	from.global_position = Vector2(at.x, y)
	from.volume_db = loud - at.y * QUIETER
	if from.stream != what:
		from.stream = what
	from.play()


func _show() -> void:
	var is_here := at.y < HERE
	var z := HERE_Z if is_here else BEHIND_Z
	_figure.z_index = z.x
	_front.z_index = z.y
	puppet.figure.z_index = 0 if is_here else BEHIND_Z.y
	_pose.at = at
	_pose.sink = _sink.value - _over
	_pose.edge = 0.0
	_pose.flare = _flare
	_pose.take_feet(gait)
	_pose = _figure.capture(_pose)
	_front_pose.at = at
	_front_pose.floor_y = water - build.stands + _sink.value - _over
	_front_pose.cross = _cross
	_front_pose.swing = _bell.value
	_front_pose.glow = _flare
	_hand_pose.copy_from(_front_pose)
	_front_pose = _front.capture(_front_pose)
	_hand_pose = _hand.capture(_hand_pose)
