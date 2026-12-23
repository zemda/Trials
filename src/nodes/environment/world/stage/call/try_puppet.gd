class_name TryPuppet
extends LimpFigure
## One of his tries on strings. Acts it, and where it ends it hangs until all of them bow.

const FEET := Vector2(0.0, 3.0)
## s until what hangs has come to rest
const SETTLES := 1.4
const SWAY := Vector2(2.2, 1.1)
const STRING := Color(0.93, 0.86, 0.68)
const STRINGS := PuppetFigure.STRINGS
const BENT := 1.05
const BENDS: Array[int] = [RigPose.CHEST, RigPose.HEAD, RigPose.SHOULDER_L, RigPose.SHOULDER_R, RigPose.ELBOW_L, RigPose.ELBOW_R, RigPose.HAND_L, RigPose.HAND_R]

## s after the others
var waits := 0.0
## times as fast as he was
var rate := 1.0
var first_sample := 0.0
var last_sample := 0.0
var track: RecordedPlayer
var ceiling := 0.0
## of its strings, many of them would be a curtain
var strings_seen := 0.32
## px beside its place from where they let it down, none for one who comes on his own feet
var comes_from := Vector2.ZERO
var comes_in := 0.7
## s when it has come down
var stands_at := 0.0

var _rig: PlayerRig
var _drawn := RigPose.new()
var _limp := RigPose.new()
var _stands := RigPose.new()
var _stood_at := Vector2.ZERO
var _place := Vector2.ZERO
var _last_place := Vector2.ZERO
var _last_velocity := Vector2.ZERO
var _is_first := true
var _is_new := true
var _hangs := false
var _hung := 0.0
var _phase := 0.0
## 0 as it hangs, 1 on its feet
var _up := 0.0
var _bow := 0.0


func act_in(room: SubViewport, tries: RecordedPlayer, nth: int) -> void:
	track = tries
	_phase = nth * 2.4
	last_sample = track.size() - 1
	_rig = PuppetFigure.RIG.instantiate()
	room.add_child(_rig)
	# it blends between its own ticks
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	visible = false


func comes_at() -> float:
	return stands_at - comes_in


func is_new() -> bool:
	return _is_new


## s until it has come to its end
func ends_at() -> float:
	return waits + (last_sample - first_sample) / (rate * GhostRecorder.SAMPLE_RATE)


func hangs() -> bool:
	return _hangs


func act(time: float, delta: float) -> void:
	var sample := clampf(first_sample + (time - waits) * rate * GhostRecorder.SAMPLE_RATE, first_sample, last_sample)
	if _is_new:
		_step(sample, Vector2.ZERO, delta)
		_stands.copy_from(_rig.view.current_pose())
		_stood_at = _place
		_is_first = true
		_is_new = false
		visible = true
	_step(sample, comes_from * (1.0 - smoothstep(0.0, 1.0, (time - comes_at()) / comes_in)), delta)


func _step(sample: float, beside: Vector2, delta: float) -> void:
	_place = track.place_between(sample) + beside
	var row := int(sample)
	var flip := track.is_flipped_at(row)
	if _is_first:
		_rig.reset_pose(_place, -1.0 if flip else 1.0)
	var state := track.figure_at(row)
	if beside != Vector2.ZERO:
		state &= ~RigStateCodec.BIT_FLOOR
	RigStateCodec.apply(_rig.input, state, _place, flip, delta, _is_first, _last_place, _last_velocity)
	FigureState.apply(_rig.input, state, _place)
	_last_place = _place
	_last_velocity = _rig.input.velocity
	_rig.step(delta)
	_is_first = false


## nobody pulls any more
func hang() -> void:
	_hangs = true
	_go_limp(_rig.view.current_pose())
	for i in STRINGS:
		var top := _place + PuppetFigure.HANGS[i] + Vector2(PuppetFigure.TIED_AT[i].x * 0.4, -200.0)
		var end := _bones.add_point(top)
		_bones.pinned[end] = 1
		_bones.tie(end, PuppetFigure.PULLS[i], top.distance_to(_place + PuppetFigure.HANGS[i]))
	_bones.keep = 0.985
	_bones.iterations = 6
	_rig.queue_free()
	_rig = null


func swing(delta: float) -> void:
	_hung += delta
	if _hung < SETTLES:
		_remember()
		_bones.step(GRAVITY, delta)


## up 0 to 1 on its feet again, bow 0 to 1 how deep
func thank(up: float, bow: float) -> void:
	_up = up
	_bow = bow


func show_at(fraction: float) -> void:
	if _hangs:
		_sway()
		if _hung > SETTLES + 0.1 and _up <= 0.0:
			return
		_follow_bones()
		_drawn.copy_from(_pose)
	else:
		_drawn.blend(_rig.view.last_pose(), _rig.view.current_pose(), fraction)
	var at := _drawn.points[RigPose.ROOT]
	if _hangs:
		at = _place
	_drawn.carry(-at)
	if _up > 0.0:
		_get_up()
	if not _hangs:
		position = at + _lifted()
	queue_redraw()


func _sway() -> void:
	var calm := smoothstep(0.0, SETTLES, _hung) * (1.0 - _up)
	var aside := SWAY.x * calm * sin(_hung * SWAY.y + _phase)
	position = _place + _lifted() + Vector2(aside, 0.0)
	rotation = aside / 200.0


## a larger one stands on the same ground
func _lifted() -> Vector2:
	return FEET * (1.0 - scale.y)


func _get_up() -> void:
	var up := smoothstep(0.0, 1.0, _up)
	_pose.copy_from(_stands)
	_pose.carry(-_stood_at)
	_pose.eyes_shut = false
	var hips := _pose.points[RigPose.HIPS]
	for point in BENDS:
		_pose.points[point] = hips + (_pose.points[point] - hips).rotated(BENT * _bow * (1.0 if _pose.yaw >= 0.0 else -1.0))
	_limp.copy_from(_drawn)
	_drawn.blend(_limp, _pose, up)


func _draw() -> void:
	var tone := Color(STRING, strings_seen)
	for i in STRINGS:
		var end := _drawn.points[PuppetFigure.SEEN_AT[i]] + (PuppetFigure.CROWN if i == PuppetFigure.NECK else Vector2.ZERO)
		draw_line(end, Vector2(PuppetFigure.TIED_AT[i].x * 0.4, (ceiling - position.y) / scale.y), tone, 1.0)
	RigPainter.paint(self, _drawn)
	if _drawn.holds():
		RigPainter.paint_held(self, _drawn)
