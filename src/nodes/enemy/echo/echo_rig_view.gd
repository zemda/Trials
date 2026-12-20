extends Node

const RIG_SCENE := preload("res://nodes/player/rig/player_rig.tscn")
const ECHO_GROUP_SHADER := preload("res://assets/shaders/echo_group.gdshader")
const RigPose := preload("res://nodes/player/rig/rig_pose.gd")

var rig: PlayerRig

var _group: CanvasGroup
var _material: ShaderMaterial
var _started := false
var _last_pos := Vector2.ZERO
var _last_vel := Vector2.ZERO
var _trail_poses: Array = []
var _trail_has := PackedByteArray()
var _trail_snaps: Array[RigSnapshot] = []


func setup(slots: int) -> void:
	_material = ShaderMaterial.new()
	_material.shader = ECHO_GROUP_SHADER
	_group = CanvasGroup.new()
	_group.name = "EchoRigGroup"
	_group.top_level = true
	_group.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_group.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_group.z_index = 1
	_group.z_as_relative = false
	_group.fit_margin = 6.0
	_group.clear_margin = 6.0
	_group.material = _material
	_group.visible = false
	add_child(_group)
	rig = RIG_SCENE.instantiate() as PlayerRig
	add_child(rig)
	rig.attach_view_to(_group)
	_trail_poses.resize(slots)
	for i in slots:
		_trail_poses[i] = RigPose.new()
	_trail_has.resize(slots)
	var trail_mat := ShaderMaterial.new()
	trail_mat.shader = ECHO_GROUP_SHADER
	for j in Echo.TRAIL:
		var snap := RigSnapshot.new()
		snap.material = trail_mat
		snap.self_modulate = Color(Echo.TRAIL_TINT, Echo.TRAIL_ALPHA[j])
		snap.z_index = 0
		snap.z_as_relative = false
		snap.visible = false
		add_child(snap)
		_trail_snaps.append(snap)


func clear_held() -> void:
	_group.self_modulate = Color.WHITE


func set_held(tint: Color) -> void:
	_group.self_modulate = Color(tint.r, tint.g, tint.b, _group.self_modulate.a)
	_hide_trail()


func hide_all() -> void:
	_group.visible = false
	_hide_trail()


func present(shake: Vector2, fraction: float) -> void:
	_group.global_position = shake
	rig.view.manual_fraction = fraction


func apply(echo: Echo, tape: EchoTape, target: int, clock: int, first_clock: int,
		shown_ticks: PackedInt32Array, pos_to: Vector2, visible_now: bool, cut: bool,
		held: bool, line_points: PackedVector2Array, flash: float, dissolve: float, alpha: float) -> void:
	_group.visible = visible_now
	if echo.state == Echo.State.FORMING or echo.state == Echo.State.LIVE:
		var slot := clock % _trail_poses.size()
		if visible_now:
			var pos := tape.position_at(target)
			var flip := tape.flip_at(target)
			var fresh := cut or not _started
			if fresh:
				rig.reset_pose(pos, -1.0 if flip else 1.0)
				_started = true
			var dt := 1.0 / float(Engine.physics_ticks_per_second)
			RigStateCodec.apply(rig.input, tape.rig_state_at(target), pos, flip, dt,
					fresh, _last_pos, _last_vel, line_points)
			_last_pos = pos
			_last_vel = rig.input.velocity
			rig.step(dt)
			(_trail_poses[slot] as RigPose).copy_from(rig.body.pose)
			_trail_has[slot] = 1
		else:
			_started = false
			_trail_has[slot] = 0
	_material.set_shader_parameter("flash", flash)
	_material.set_shader_parameter("dissolve", dissolve)
	_group.self_modulate.a = alpha
	_update_trail(echo, tape, clock, first_clock, shown_ticks, pos_to, held)


func _update_trail(echo: Echo, tape: EchoTape, clock: int, first_clock: int,
		shown_ticks: PackedInt32Array, pos_to: Vector2, held: bool) -> void:
	if echo.state != Echo.State.LIVE or held:
		_hide_trail()
		return
	var slots := _trail_poses.size()
	for j in Echo.TRAIL:
		var snap := _trail_snaps[j]
		var then := clock - Echo.TRAIL_STEP * (j + 1)
		if then < first_clock:
			snap.visible = false
			continue
		var slot := then % slots
		var past := shown_ticks[slot]
		if _trail_has[slot] == 0 or past < echo.start_tick or not tape.has(past) or not tape.shown_at(past) \
				or tape.position_at(past).distance_to(pos_to) < Echo.TRAIL_MIN_GAP * (j + 1):
			snap.visible = false
			continue
		snap.visible = true
		snap.set_pose(_trail_poses[slot])


func _hide_trail() -> void:
	for snap in _trail_snaps:
		snap.visible = false
