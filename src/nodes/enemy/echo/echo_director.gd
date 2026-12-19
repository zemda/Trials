class_name EchoDirector
extends Node2D

const META := &"echo_director"
const ECHO_SCENE := preload("res://nodes/enemy/echo/Echo.tscn")
const TAPE_MARGIN := Echo.TRAIL * Echo.TRAIL_STEP + 4
const THREAD_HEIGHT := EchoOverlay.THREAD_HEIGHT

var tape: EchoTape
var clock := 0
var paused := false
var kills := 0
var tick_usec := 0
var usec_total := 0
var ticks_measured := 0

var _shrines: Array[EchoShrine] = []
var _wards: Array[EchoWard] = []
var _stills: Array[EchoStill] = []
var _echoes: Array[Echo] = []
var _checkpoints: Array[Node] = []
var _player: Player
var _sampler: EchoSampler
var _waiting_for_respawn := false
var _last_body := Rect2()
var _has_last_body := false
var _overlay: EchoOverlay


static func of(node: Node) -> EchoDirector:
	var level := node
	while level.get_parent() != null and level.get_parent() != node.get_tree().root:
		level = level.get_parent()
	var director: EchoDirector = level.get_meta(META) if level.has_meta(META) else null
	if director == null:
		director = EchoDirector.new()
		director.name = "EchoDirector"
		level.set_meta(META, director)
		level.add_child.call_deferred(director)
	return director


func add_shrine(shrine: EchoShrine) -> void:
	_shrines.append(shrine)
	shrine.tree_exiting.connect(_shrines.erase.bind(shrine))


func add_ward(ward: EchoWard) -> void:
	_wards.append(ward)
	ward.tree_exiting.connect(_wards.erase.bind(ward))


func add_still(still: EchoStill) -> void:
	_stills.append(still)
	still.tree_exiting.connect(_stills.erase.bind(still))


func echoes() -> Array[Echo]:
	return _echoes


func _ready() -> void:
	if _shrines.is_empty():
		get_parent().remove_meta(META)
		set_physics_process(false)
		queue_free()
		return
	process_physics_priority = 100
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_player = GameManager.get_player()
	if _player == null:
		set_physics_process(false)
		return
	_sampler = EchoSampler.new(_player)
	_player.player_death.connect(_on_player_death)
	for checkpoint in get_tree().get_nodes_in_group("checkpoints"):
		if get_parent().is_ancestor_of(checkpoint):
			_checkpoints.append(checkpoint)
			checkpoint.checkpoint_activated.connect(_on_checkpoint_activated)
	tape = EchoTape.new(_needed_ticks())
	_overlay = EchoOverlay.new(_echoes)
	add_child(_overlay)


func _exit_tree() -> void:
	if is_instance_valid(_player) and _player.player_death.is_connected(_on_player_death):
		_player.player_death.disconnect(_on_player_death)
	for checkpoint in _checkpoints:
		if is_instance_valid(checkpoint) and checkpoint.checkpoint_activated.is_connected(_on_checkpoint_activated):
			checkpoint.checkpoint_activated.disconnect(_on_checkpoint_activated)


func _physics_process(_delta: float) -> void:
	var started := Time.get_ticks_usec()
	_step()
	tick_usec = Time.get_ticks_usec() - started
	if not _echoes.is_empty():
		usec_total += tick_usec
		ticks_measured += 1


func is_live() -> bool:
	return is_instance_valid(_player) and not _player.is_dead and _player.visible \
			and _player.is_physics_processing() and _player.can_process()


func _step() -> void:
	if not is_live():
		return
	var respawned := _waiting_for_respawn
	_waiting_for_respawn = false
	var body := player_rect()
	var walked := _has_last_body and not respawned and body.position.distance_to(_last_body.position) <= EchoTape.JUMP
	var sweep := body.merge(_last_body) if walked else body
	_last_body = body
	_has_last_body = true
	paused = _in_still(_player.global_position)
	if paused:
		for echo in _echoes:
			echo.hold()
		_kill_if_touching(body)
		return
	clock += 1
	if respawned:
		_resume_sections()
	for shrine in _shrines:
		if shrine.is_armed() and shrine.trigger_rect().intersects(sweep):
			_wake(shrine, clock, clock)
	if _recording():
		_sampler.record(tape, clock)
	for ward in _wards:
		if ward.trigger_rect().intersects(sweep):
			_end_tagged(ward, clock)
	for echo in _echoes:
		var was_dissolving := echo.state == Echo.State.DISSOLVING
		echo.step(clock, tape)
		if not was_dissolving and echo.state == Echo.State.DISSOLVING:
			_flare_ward_at(tape.position_at(echo.tick))
	_drop_gone()
	_kill_if_touching(body)
	_overlay.update_thread(tape, clock)


func _needed_ticks() -> int:
	var longest := 0
	for shrine in _shrines:
		longest = maxi(longest, shrine.longest_delay_ticks())
	return longest + TAPE_MARGIN


func _wake(shrine: EchoShrine, start: int, appear: int) -> void:
	var needed := _needed_ticks()
	if needed > tape.size:
		tape = tape.grown(needed)
	shrine.wake(start)
	for index in shrine.count:
		var echo: Echo = ECHO_SCENE.instantiate()
		add_child(echo)
		echo.setup(shrine, index, start, appear, _sampler.frames)
		_echoes.append(echo)
		_overlay.show_markers()


func _end_tagged(ward: EchoWard, tick: int) -> void:
	for shrine in _shrines:
		if shrine.phase == EchoShrine.Phase.AWAKE and shrine.tag == ward.tag:
			shrine.end(tick)


func _recording() -> bool:
	for shrine in _shrines:
		if shrine.phase == EchoShrine.Phase.AWAKE:
			return true
	return false


func _drop_gone() -> void:
	for i in range(_echoes.size() - 1, -1, -1):
		var echo := _echoes[i]
		if echo.is_gone():
			_echoes.remove_at(i)
			echo.queue_free()
	for shrine in _shrines:
		if shrine.phase == EchoShrine.Phase.ENDING and not _has_echoes_of(shrine):
			shrine.finish()


func _has_echoes_of(shrine: EchoShrine) -> bool:
	for echo in _echoes:
		if echo.shrine == shrine:
			return true
	return false


func _kill_if_touching(body: Rect2) -> void:
	for echo in _echoes:
		if echo.is_deadly() and echo.kill_rect().intersects(body):
			kills += 1
			_player.die()
			return


func player_rect() -> Rect2:
	return _sampler.body_rect()


func thread_points() -> PackedVector2Array:
	return _overlay.thread_points()


func _in_still(point: Vector2) -> bool:
	for still in _stills:
		if still.contains(point):
			return true
	return false


func _flare_ward_at(point: Vector2) -> void:
	var nearest: EchoWard = null
	for ward in _wards:
		if ward.trigger_rect().grow(16.0).has_point(point) and (nearest == null \
				or ward.global_position.distance_to(point) < nearest.global_position.distance_to(point)):
			nearest = ward
	if nearest != null:
		nearest.flare()


func _on_player_death() -> void:
	for echo in _echoes:
		echo.vanish()
		echo.queue_free()
	_echoes.clear()
	for shrine in _shrines:
		if shrine.phase == EchoShrine.Phase.ENDING:
			shrine.finish()
	tape.clear()
	_overlay.clear()
	_waiting_for_respawn = true


func _on_checkpoint_activated(checkpoint: Node) -> void:
	for shrine in _shrines:
		shrine.note_checkpoint(checkpoint)
		if shrine.end_at_checkpoint and shrine.phase == EchoShrine.Phase.AWAKE:
			shrine.end(clock)


func _latest_checkpoint() -> Node:
	for checkpoint in _checkpoints:
		if is_instance_valid(checkpoint) and checkpoint.is_latest():
			return checkpoint
	return null


func _resume_sections() -> void:
	var latest := _latest_checkpoint()
	for shrine in _shrines:
		if shrine.is_armed():
			continue
		if shrine.is_inside(latest):
			_wake(shrine, clock, clock + roundi(shrine.respawn_grace * Engine.physics_ticks_per_second))
		elif shrine.is_after(latest):
			shrine.finish()
		else:
			shrine.rearm()
