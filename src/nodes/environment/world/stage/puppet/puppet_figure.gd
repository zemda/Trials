class_name PuppetFigure
extends LimpFigure
## The wooden one. It hangs on its strings without a will, or acts what he did, and goes over from one to the other.

## a foot is set down
signal stepped

enum { NECK, WRIST_L, WRIST_R, SHIN_L, SHIN_R, STRINGS }

const RIG := preload("res://nodes/player/rig/player_rig.tscn")
## from the middle of the cross to where each string is tied to it
const TIED_AT: Array[Vector2] = [Vector2.ZERO, Vector2(-25.0, 3.0), Vector2(25.0, 3.0), Vector2(-10.0, 5.0), Vector2(10.0, 5.0)]
const PULLS: Array[int] = [HEAD, HAND_L, HAND_R, FOOT_L, FOOT_R]
const SEEN_AT: Array[int] = [RigPose.HEAD, RigPose.HAND_L, RigPose.HAND_R, RigPose.KNEE_L, RigPose.KNEE_R]
## where the strings hold head, hands and feet when it hangs, over its place
const HANGS: Array[Vector2] = [Vector2(0.0, -30.0), Vector2(-15.0, -23.0), Vector2(15.0, -19.0), Vector2(-5.0, 1.0), Vector2(5.0, -4.0)]
const CROWN := Vector2(0.0, -16.0 * RigPose.CELL)
## how fast the cross goes after it (1/s)
const FOLLOWS := 16.0
const WAKES_IN := 0.18
const STRING := Color(0.93, 0.86, 0.68, 0.6)
## px each string hangs aside when the hand lets it go, and how far the hand comes down for one px of the head
const HANGS_ASIDE: Array[float] = [7.0, -12.0, 13.0, -9.0, 8.0]
const GIVES := 2.2
const BENDS := 8
## pegs in its joints
const PEGS: Array[int] = [RigPose.ELBOW_L, RigPose.ELBOW_R, RigPose.KNEE_L, RigPose.KNEE_R, RigPose.HIPS]
const PEG := Color(0.1, 0.06, 0.04)

## the cross over its place
@export var hangs_from := Vector2(0.0, -212.0)
## off when what it wears hangs on them
@export var shows_strings := true

## what it is cut from
var wood := "pine"
## the hand up there
var cross := Vector2.ZERO
## how large it looks, 1 on the play plane
var size := 1.0

var _cross_before := Vector2.ZERO
var _size_before := 1.0
# stands still in what hangs on the strings
var _is_carried := false
var _carried := RigPose.new()
var _carried_at := Vector2.ZERO
## px its head has come down on folded knees, below 0 it stands
var _folded := -1.0
var _folded_before := -1.0
var _slack := PackedVector2Array()
var _rig: PlayerRig
var _acted := RigPose.new()
var _shown := RigPose.new()
var _wants_to := false
## 0 hangs, 1 acts
var _will := 0.0
var _last_place := Vector2.ZERO
var _last_velocity := Vector2.ZERO
## the one at its neck while it climbs it
var _climbed := TiedString.new()
var _figure := PosePicture.new()
var _fists := PosePicture.new()
## the last tick somebody led it
var _moved_in := 0
var _costume: Costume
var _look: CostumeLook

@onready var _rigging: Node2D = $Rigging
@onready var _hand: Sprite2D = $Hand
@onready var shadow: ShadowThrower = $Shadow


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_figure)
	_rig = RIG.instantiate()
	add_child(_rig)
	_rig.view.visible = false
	for foot in _rig.body.legs.stepper.feet:
		foot.set_down.connect(stepped.emit)
	_climbed.z_index = 1
	_climbed.fades = 0.0
	_climbed.knot = 0.0
	_climbed.head = 0.0
	_climbed.is_led = true
	add_child(_climbed)
	move_child(_rigging, -1)
	_fists.painter = RigPainter.paint_held
	_fists.z_index = 2
	add_child(_fists)
	carve(material)
	_rigging.draw.connect(_draw_strings)
	_rigging.visible = shows_strings
	_hand.visible = shows_strings
	shadow.source = func() -> RigPose: return _shown if visible else null
	visible = false


## the grain goes with each one, so it needs a material of its own
func carve(from: Material) -> void:
	material = from.duplicate() if from != null else null
	if from != null and from.resource_path.ends_with(".tres"):
		wood = from.resource_path.get_file().get_basename()
	_figure.material = material
	_fists.material = material


func pose() -> RigPose:
	return _shown


## lets it hang from the cross at its height over a place
func hang(place: Vector2) -> void:
	_rig.reset_pose(place)
	_rig.step(1.0 / Engine.physics_ticks_per_second)
	cross = place + hangs_from
	_cross_before = cross
	_folded = -1.0
	visible = true
	if not shows_strings:
		_stand_still(_rig.view.current_pose())
		return
	_will = 0.0
	_lose_will(_rig.view.current_pose())
	for i in STRINGS:
		_bones.points[PULLS[i]] = place + HANGS[i]
		_bones.previous[PULLS[i]] = place + HANGS[i]
	_remember()


## null takes it off
func wear(costume: Costume, flip: bool) -> void:
	if costume != _costume:
		_costume = costume
		if _look != null:
			_look.queue_free()
			_look = null
		if costume != null:
			_put_on(costume.look.duplicate())
	if _look != null:
		_look.flip_h = flip


func _put_on(look: CostumeLook) -> void:
	_look = look
	_look.top_level = false
	_look.z_as_relative = true
	_look.z_index = -1 if look.is_behind() else 3
	_look.visible = true
	add_child(_look)


func lose_will() -> void:
	_folded = -1.0
	if shows_strings:
		_lose_will(_shown)
	else:
		_stand_still(_shown)


## how far its head is down now
func folded() -> float:
	return maxf(_folded, 0.0)


## its knees give way and the strings hang loose, down is how far its head has come
func fold(down: float) -> void:
	if _folded < 0.0:
		_folded = 0.0
		_stand_still(_shown)
	_folded_before = _folded
	_folded = down
	_moved_in = Engine.get_physics_frames()
	_cross_before = cross
	cross.y += (_folded - _folded_before) * GIVES
	if shows_strings:
		_lead_string(_shown.points[RigPose.HEAD] + CROWN, NAN, 0.0, 1.0 / Engine.physics_ticks_per_second)


func act(track: RecordedPlayer, sample: int, place: Vector2, is_first: bool) -> void:
	var step := 1.0 / Engine.physics_ticks_per_second
	var flip := track.is_flipped_at(sample)
	_folded = -1.0
	if is_first:
		_rig.reset_pose(place, -1.0 if flip else 1.0)
		_wants_to = true
		_is_carried = false
	var state := track.figure_at(sample)
	RigStateCodec.apply(_rig.input, state, place, flip, step, is_first, _last_place, _last_velocity)
	FigureState.apply(_rig.input, state, place)
	_last_place = place
	_last_velocity = _rig.input.velocity
	_rig.step(step)
	pull(cross.lerp(place + hangs_from, 1.0 - exp(-FOLLOWS * step)))
	if shows_strings:
		var crown: Vector2 = _rig.view.current_pose().points[RigPose.HEAD] + CROWN
		var held_at := _rig.input.rope_grip.x if _rig.input.on_rope else NAN
		_lead_string(crown, held_at, _rig.input.climbed, step)


## the string at its neck while it climbs it, the other times that one is drawn like the rest
func _lead_string(crown: Vector2, held_at: float, climbed: float, delta: float) -> void:
	var takes_hold := is_nan(_climbed.held_at) and not is_nan(held_at)
	_climbed.held_at = held_at
	_climbed.visible = not is_nan(held_at) or _climbed.is_used()
	if not _climbed.visible:
		_climbed.restart()
		return
	_climbed.length = crown.y - cross.y
	_climbed.lean = (crown.x if is_nan(held_at) else held_at) - cross.x
	_climbed.step(crown, crown.x, climbed, delta)
	if takes_hold:
		_climbed.pluck()


## moves the cross, what is limp swings after it
func pull(to: Vector2) -> void:
	_moved_in = Engine.get_physics_frames()
	_cross_before = cross
	cross = to
	_size_before = size
	if _will < 1.0 and shows_strings:
		_remember()
		for i in STRINGS:
			_bones.points[COUNT + i] = cross + TIED_AT[i]
		var step := 1.0 / Engine.physics_ticks_per_second
		_bones.step(GRAVITY, step)
		if not _wants_to:
			_lead_string(_bones.points[HEAD] - HALF_HEAD, NAN, 0.0, step)


func _lose_will(from: RigPose) -> void:
	_wants_to = false
	_will = minf(_will, 0.99)
	_go_limp(from)
	for i in STRINGS:
		var end := _bones.add_point(cross + TIED_AT[i])
		_bones.pinned[end] = 1
		_bones.tie(end, PULLS[i], (TIED_AT[i] + hangs_from).distance_to(HANGS[i]))
	_bones.keep = 0.985
	_bones.iterations = 6


func _stand_still(pose: RigPose) -> void:
	_is_carried = true
	_carried.copy_from(pose)
	_carried.eyes_shut = true
	_carried_at = cross


func _process(delta: float) -> void:
	if not visible:
		return
	_will = move_toward(_will, float(_wants_to), delta / WAKES_IN) if shows_strings else 1.0
	var fraction := Engine.get_physics_interpolation_fraction() if get_tree().physics_interpolation and _is_moving() else 1.0
	var seen := lerpf(_size_before, size, fraction)
	global_transform = Transform2D(0.0, Vector2.ONE * seen, 0.0, DepthPlane.view_center(get_viewport()) * (1.0 - seen))
	_acted.blend(_rig.view.last_pose(), _rig.view.current_pose(), fraction)
	if _is_carried:
		_shown.copy_from(_carried)
		if _folded < 0.0:
			_shown.carry(_cross_before.lerp(cross, fraction) - _carried_at)
		else:
			FoldedPose.bend(_shown, lerpf(_folded_before, _folded, fraction))
	elif _will < 1.0:
		_follow_bones()
		_shown.blend(_pose, _acted, _will)
		_shown.eyes_shut = _will < 0.5
	else:
		_shown.copy_from(_acted)
	_place_shown(fraction)
	_figure.set_pose(_shown)
	_fists.visible = _shown.holds()
	if _fists.visible:
		_fists.set_pose(_shown)
	if _look != null:
		_look.position = _look.seat(_shown)
		_look.move(_rig.input, delta)
	_rigging.position = _cross_before.lerp(cross, fraction)
	_hand.position = _rigging.position
	shadow.position = _shown.points[RigPose.HEAD]
	if material != null:
		(material as ShaderMaterial).set_shader_parameter(&"held_at", _shown.points[RigPose.HEAD])
	_rigging.queue_redraw()


# held in its last tick it would swing between the two
func _is_moving() -> bool:
	return Engine.get_physics_frames() <= _moved_in + 1


func _place_shown(_fraction: float) -> void:
	pass


func _draw_strings() -> void:
	var of_hands := Color(STRING, STRING.a * (1.0 - _climbed.hold()))
	for i in STRINGS:
		if i == NECK and _climbed.visible:
			continue
		var end := _shown.points[SEEN_AT[i]] + (CROWN if i == NECK else Vector2.ZERO)
		var tone := of_hands if i == WRIST_L or i == WRIST_R else STRING
		if _folded > 0.0:
			_draw_slack(TIED_AT[i], end - _rigging.position, HANGS_ASIDE[i] * minf(_folded / FoldedPose.CHEST, 1.0), tone)
		else:
			_rigging.draw_line(TIED_AT[i], end - _rigging.position, tone, 1.0)
	for joint in PEGS:
		_rigging.draw_circle(_shown.points[joint] - _rigging.position, 1.0, PEG)


func _draw_slack(from: Vector2, to: Vector2, aside: float, tone: Color) -> void:
	_slack.resize(BENDS + 1)
	for i in BENDS + 1:
		var way := float(i) / BENDS
		_slack[i] = from.lerp(to, way) + Vector2(aside * sin(PI * way * way), 0.0)
	_rigging.draw_polyline(_slack, tone, 1.0)
