class_name StoneFigure
extends AnimatableBody2D
## Somebody who turned to stone in the middle of a step. Once he has gone past it gets up and comes after him in the dark
## behind his back, right up to him, with its hand out. It stops in the tick he turns round, and then one can stand on it.

## off its knees, behind his back
signal rose

const LOOK := &"look"
const EYES := &"eyes"
const THERE := &"there"
const MOON := &"moon"
const GROUP := &"stone_figures"
## hearts beside his own, a figure goes to the nearest
const BAIT := &"stone_bait"
## what it cannot walk through, wall_rect() in world px
const WALLS := &"stone_walls"
## what carries it besides the ground of the level
const FLOORS := &"stone_floors"
## nobody sees it move: what is left of it then, and s until it can be made out again
const GHOST := 0.1
const SETTLES := 0.35
## of its breast
const HEART := Vector2(0.0, -30.0)
## px of its shoulders and half their width, as it is drawn
const HEIGHT := 46.0
## px of a gate over its floor once it took it on, he fits through that
const KNELT := 35.0
const HALF := 13.0
## pictures of the strip
enum Pose { KNEELS, RISES, STANDS, REACHES, BEGS }

## px it keeps from him, as far as its hand goes
@export var reach := 38.0
## px to the left and right of where it knelt that it goes to, never further than its floor
@export var leash := Vector2(40.0, 260.0)
@export var speed := 270.0
## px he has to be past its face
@export var wakes := 34.0
## s to get up from its knees
@export var getting_up := 0.35
## 1 kneels looking right, -1 left
@export_range(-1, 1, 2) var facing := 1
## it waits on its feet instead of on its knees
@export var stands := false
## px of its shoulders over its floor, all of it grows with them
@export var shoulders := HEIGHT
## it sleeps until he stands in here, the frame of its beat
@export var beat: Control
## px above or below its floor that still are its storey
@export var storey := 48.0
## what it wears of the same stone
@export var limbs: Array[Sprite2D] = []
## it stays out of the light of the flame he stands at
@export var shuns_fire := false
## 0 to 1, moonlight on its edges that is always there
@export_range(0.0, 1.0, 0.05) var moonlit := 0.0
@export_group("Rocking")
## it walks like a heavy statue that is moved from edge to edge: px of one turn, and rad it leans
@export var stride := 15.0
@export var lean := 0.075
@export var foot := 9.0
## px of the plinth it knelt on
@export var plinth := 11.0

## unseen long enough to move
var stirs := false
## 0 on its knees, 1 up
var risen := 0.0
var walked := 0.0
## px per s it went this tick
var pace := 0.0
## px its shoulders are over its floor
var top := HEIGHT
## world x of the weight it carries
var load_x := 0.0
## 0 to 1, how bright its edges are in the dark
var moon := 0.0
var flame: FlameLight

var _gaze: PlayerGaze
var _player: Player
var _look := 0.0
var _there := 1.0

@onready var _home := position
@onready var _size := shoulders / HEIGHT
@onready var _art: Sprite2D = $Art
@onready var _shape: CollisionShape2D = $Shape
@onready var _dust: CPUParticles2D = $Dust
@onready var _plinth: Sprite2D = $Plinth
@onready var _grind: StoneGrind = $Grind
@onready var _screen: VisibleOnScreenNotifier2D = $Screen
@onready var _fsm: FSM = $FSM
@onready var _bears: FSMState = $FSM/state_bear


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	add_to_group(SwitchPlate.STONES)
	add_to_group(GROUP)
	process_physics_priority = -20


func _ready() -> void:
	_gaze = PlayerGaze.of(self)
	flame = FlameLight.of(self)
	_player = GameManager.get_player()
	_plinth.global_position = global_position
	_plinth.scale = Vector2(facing, 1.0) * _size
	plinth *= _size
	if _size != 1.0:
		var box := RectangleShape2D.new()
		box.size = (_shape.shape as RectangleShape2D).size * _size
		_shape.shape = box
		_shape.position.y = box.size.y * -0.5
	_fsm.host = self
	reset()


func _physics_process(delta: float) -> void:
	# a restart frees him while the level is still up
	if not is_instance_valid(_player):
		return
	# it has to pass close by to be woken
	if risen == 0.0 and absf(_player.global_position.x - global_position.x) > ReplayTrack.REACH.x:
		return
	var seen := _gaze.holds(global_position + HEART) or _carries()
	_look = 1.0 if seen else maxf(_look - delta / PlayerGaze.HOLDS, 0.0)
	stirs = not seen and _look == 0.0
	pace = 0.0
	_there = minf(_there + delta / SETTLES, 1.0)
	if stirs:
		_shape.disabled = true
	elif seen and risen == 1.0 and _shape.disabled and _fsm.current_state != _bears:
		# never around him, and kneeling at the side of the street it is in nobody's way
		_shape.disabled = _player.body_rect().grow(1.0).intersects(_box())
	_fsm.step(delta)
	if pace > 0.0:
		_there = GHOST
	_dust.emitting = pace > 0.0
	_grind.follow(pace)


func _process(_delta: float) -> void:
	if not _screen.is_on_screen():
		return
	var lit := 1.0 if _gaze.sees(_art.global_position) else _look
	_come_out(_art, lit)
	_light(_plinth, 1.0 if _gaze.sees(_plinth.global_position) else _look)
	for limb in limbs:
		_come_out(limb, lit)
	_art.position.x = PlayerGaze.shiver(_look)


func _come_out(part: Sprite2D, look: float) -> void:
	_light(part, look)
	part.set_instance_shader_parameter(THERE, _there)
	part.set_instance_shader_parameter(MOON, moon)


func _light(stone: Sprite2D, look: float) -> void:
	stone.set_instance_shader_parameter(LOOK, look)
	stone.set_instance_shader_parameter(EYES, _gaze.eyes())


func reset() -> void:
	position = _home
	stirs = false
	risen = 1.0 if stands else 0.0
	walked = 0.0
	pace = 0.0
	top = shoulders
	_look = 0.0
	_there = 1.0
	moon = moonlit
	face(facing)
	pose(Pose.STANDS if stands else Pose.KNEELS, not stands)
	if stands:
		_plinth.hide()
	_shape.set_deferred(&"disabled", true)
	_grind.hush()
	_fsm.change_state_to_default()
	reset_physics_interpolation()


func is_up() -> bool:
	return risen == 1.0


## he stands in the light of a flame it does not dare into
func is_shone_out() -> bool:
	return shuns_fire and flame != null and flame.falls_on(global_position.y)


## seen or not, on its knees it is too light
func press_rect() -> Rect2:
	return Rect2(global_position - Vector2(9.0, 4.0), Vector2(18.0, 5.0)) if is_up() else Rect2()


## he or his stone body is past its face, on its storey, in its beat
func woken() -> bool:
	var body := _player.body_rect()
	if _player.is_on_floor() and _is_past(Vector2(body.get_center().x, body.end.y)):
		return true
	for bait: Node2D in get_tree().get_nodes_in_group(BAIT):
		if bait.is_visible_in_tree() and _is_past(bait.global_position):
			return true
	return false


func _is_past(point: Vector2) -> bool:
	return (point.x - global_position.x) * facing >= wakes and absf(point.y - global_position.y) <= storey 			and (beat == null or beat.get_global_rect().has_point(point + HEART * 0.5))


## what it goes to, his heart or whatever is nearer than that
func heart() -> Vector2:
	var best := _player.body_rect().get_center()
	if get_tree().get_node_count_in_group(BAIT) > 0:
		for bait: Node2D in get_tree().get_nodes_in_group(BAIT):
			# a body of his that is not there calls nobody
			if bait.is_visible_in_tree() and bait.global_position.distance_squared_to(global_position) < best.distance_squared_to(global_position):
				best = bait.global_position
	return best


## a gate comes down on it
func under(gate: Rect2) -> bool:
	return absf(global_position.x - gate.get_center().x) < gate.size.x * 0.5 + HALF - 2.0 \
			and gate.position.y < global_position.y and gate.end.y > global_position.y - top


func bear(x: float) -> void:
	if _fsm.current_state != _bears:
		load_x = x
		walked = 0.0
		_fsm.change_state(_bears)
		_shape.disabled = true


func face(way: float) -> void:
	_art.scale = Vector2(way, 1.0) * _size


func faces_left() -> bool:
	return _art.scale.x < 0.0


func pose(frame: Pose, on_plinth := false) -> void:
	_art.frame = frame
	# over the edge it stands on, so its weight goes up and down
	var tilt := lean * sin(walked / stride * PI)
	_art.rotation = tilt
	_art.position.y = -foot * sin(absf(tilt)) - (plinth if on_plinth else 0.0)


## with him on its shoulders it has got what it came for
func _carries() -> bool:
	var body := _player.body_rect()
	return not _shape.disabled and body.end.y < _box().position.y + 3.0 and body.grow(2.0).intersects(_box())


func _box() -> Rect2:
	var size := (_shape.shape as RectangleShape2D).size
	return Rect2(_shape.global_position - size * 0.5, size)
