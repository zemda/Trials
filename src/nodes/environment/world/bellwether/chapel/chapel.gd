class_name Chapel
extends Node2D

signal kneels
signal trod
signal knee_broke
signal bell_tore
signal gives_way

# they have footfall()
const LOOSE := &"loose"
# seen only while he is in her too
const INDOORS := &"indoors"
const OUTDOORS := &"outdoors"
const FAR_PAIR := 2
const GONE := 3
const THUD := Vector2(2.4, 0.22)
const JOLT := Vector2(7.0, 0.6)
# of the view, there is more over him than under him on the ring
const LOOKS_UP := Vector2(0.0, -2.0)
const SAG := 5.0
const STAMP := 26.0
const BLOW := 90.0
# radians for each knee more on one side, and at the blow
const TILT := 0.011
const REEL := 0.11
const OPENS := 0.4
const BODY := Rect2(-20.0, -528.0, 616.0, 404.0)

## seconds on stiff legs
@export var stands_for := 3.8
@export var hands: Array[ChapelHand] = []
## one for each count of broken knees
@export var flags: Array[Checkpoint] = []
@export var shore: ChapelShore
@export var view: CameraRest

## a bit for each knee that is gone
@export_storage var broken := 0

var is_behind := false:
	set(value):
		if is_behind != value:
			is_behind = value
			_set_knees()
			_show_flags()
var gait: ChapelGait
# px she has come down
var drop := 0.0
var since_trod := HousePose.LONG_AGO

var _stiff := false
var _warns := false
var _sink := RigSpring.new(1.1, 0.3)
var _lean := RigSpring.new(0.6, 0.2)
var _inside := 0.0
var _fell := PackedFloat32Array()
var _knees: Array[Kneecap] = []
var _pose := ChapelPose.new()

@onready var fsm: FSM = $States
@onready var bell: Bell = $Bell
@onready var ring: ChapelRing = $Ring
@onready var gallery: ChapelGallery = $Front/Gallery
@onready var nave: ChapelNave = $Nave
@onready var _figure: ChapelFigure = $Figure
@onready var _music: MusicLead = $Music


func _init() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	_knees.assign($Knees.get_children())
	gait = ChapelGait.new(_figure.places())
	gait.footfall.connect(_on_footfall)
	bell.struck.connect(func() -> void: (fsm.current_state as ChapelState).rung())
	for i in _knees.size():
		_knees[i].struck.connect(_break.bind(i))
	for hand in hands:
		hand.gallery = gallery
		ring.waited.connect(hand.call_out)
		hand.fell.connect(_on_hand_fell)
	fsm.set_host(self)
	reset()
	_show_indoors()


func reset() -> void:
	if count() == GONE:
		HouseRows.row = HouseRows.BEHIND
	gait.lame = broken
	gait.plant()
	drop = 0.0
	_stiff = false
	_sink.snap(0.0)
	_lean.snap(_tilt())
	_fell.resize(ChapelPose.LEGS)
	_fell.fill(HousePose.LONG_AGO)
	fsm.change_state_to_default()
	is_behind = HouseRows.row > 0.0
	_set_knees()
	gallery.span = [gallery.whole, gallery.wide, gallery.pulpit, Vector2.ZERO][count()]
	gallery.reset()
	ring.reset()
	nave.reset()
	_set_scene()
	_figure.restart()


func count() -> int:
	return (broken & 1) + (broken >> 1 & 1) + (broken >> 2 & 1) + (broken >> 3 & 1)


func stiffen(on: bool) -> void:
	_stiff = on
	_set_knees()


func warn(on: bool) -> void:
	if on and not _warns:
		gives_way.emit()
	_warns = on
	for knee in _knees:
		knee.is_going = on and not knee.is_broken


func jolt() -> void:
	_shake(JOLT)
	_sink.velocity += BLOW
	toll()
	if count() == GONE:
		gallery.span = Vector2.ZERO
		bell_tore.emit()
	_set_scene()


func toll() -> void:
	if count() == GONE:
		return
	bell.deep = count() == FAR_PAIR
	bell.ring()
	bell.deep = false


func shake_loose() -> void:
	_shake(JOLT)


func _physics_process(delta: float) -> void:
	is_behind = HouseRows.row > 0.0
	fsm.step(delta)
	_sink.step(SAG * gait.in_the_air(), delta)
	nave.position.y = drop
	ring.hang(drop, delta)
	for hand in hands:
		hand.hung = ring.hung if ring.is_free else INF
	for knee in _knees:
		knee.show_edge(delta)
	_lean.step(_tilt(), delta)
	since_trod += delta
	var inside := move_toward(_inside, float(_has_him()), delta / OPENS)
	if inside != _inside:
		_inside = inside
		_show_indoors()
	for i in _fell.size():
		_fell[i] += delta
		_pose.fell[i] = _fell[i]
	_pose.sink = _sink.value * (1.0 - _inside)
	_pose.lean = _lean.value
	_pose.inside = _inside
	_pose.read(self)
	_pose = _figure.capture(_pose)


# down on the side where her knees are gone
func _tilt() -> float:
	return TILT * ((broken >> 1 & 1) + (broken >> 3 & 1) - (broken & 1) - (broken >> 2 & 1))


func _has_him() -> bool:
	var player := GameManager.get_player()
	if player == null:
		return false
	var at := player.global_position - global_position
	return BODY.has_point(at - Vector2(0.0, drop + 8.0)) or _is_down() and at.x < BODY.end.x


func _is_down() -> bool:
	return fsm.current_state == $States/Kneels


func _set_knees() -> void:
	for i in _knees.size():
		_knees[i].is_down = _is_down()
		_knees[i].is_broken = gait.is_lame(i)
		_knees[i].carries = (i > 1) == is_behind and (_stiff or gait.is_lame(i))


func _set_scene() -> void:
	var at := count()
	bell.visible = at < GONE
	bell.set_deferred("monitorable", at < GONE)
	bell.collision_layer = 16 if at < GONE else 0
	ring.is_free = at == GONE
	view.set_deferred("monitoring", true)
	view.turn_to(LOOKS_UP if at == GONE else Vector2.ZERO)
	# the first silence in this world
	_music.silent = at == GONE
	nave.tear_open(at == GONE)
	for hand in hands:
		hand.listens = at > 0
	if at == GONE:
		flags[GONE].global_position.x = _knees[2 if broken & 4 else 3].global_position.x
	for i in flags.size():
		flags[i].set_deferred("monitoring", i == at)
	_show_flags()


# what one stands on is not there from the other row, or gone
func _show_flags() -> void:
	var at := count()
	for i in flags.size():
		flags[i].visible = i == at and not _is_down() and (at == GONE or not is_behind)


func _break(knee: int) -> void:
	_fell[knee] = 0.0
	_lean.velocity += REEL if knee % 2 == 1 else -REEL
	broken |= 1 << knee
	knee_broke.emit()
	gait.lame = broken
	stiffen(false)
	fsm.change_state_to(fsm.states.BREAKS)


func _show_indoors() -> void:
	get_tree().set_group(INDOORS, &"modulate", Color(1.0, 1.0, 1.0, _inside))
	get_tree().set_group(OUTDOORS, &"modulate", Color(1.0, 1.0, 1.0, 1.0 - _inside))


func _on_footfall() -> void:
	since_trod = 0.0
	_sink.velocity += STAMP
	trod.emit()
	_shake(THUD)
	get_tree().call_group(LOOSE, &"footfall")


func _on_hand_fell() -> void:
	if count() < GONE:
		gallery.smash()
	if count() == GONE and hands.all(func(hand: ChapelHand) -> bool: return hand.is_lying()):
		fsm.change_state_to(fsm.states.KNEELS)
		_set_knees()
		_show_flags()


func _shake(how: Vector2) -> void:
	var player := GameManager.get_player()
	if player != null:
		player.camera.shake(how.x, how.y)
