class_name EchoDirector
extends Node2D
## One per level with a shrine: records the player while echoes are awake, moves them after the player each tick and kills on touch.
## The clock only runs while the player is alive, shown and moving outside every still zone, so the delay never changes
## and the respawn teleport is never on the tape.

const META := &"echo_director"
const ECHO_SCENE := preload("res://nodes/enemy/echo/Echo.tscn")
const MARKER := preload("res://assets/sprites/enemy/echo/echo_marker.svg")
const TAPE_MARGIN := Echo.TRAIL * Echo.TRAIL_STEP + 4
const THREAD_STEP := 3
const THREAD_HEIGHT := -13.0
const MARKER_INSET := 28.0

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
var _hook: Node2D
var _sprite: AnimatedSprite2D
var _waiting_for_respawn := false
var _last_body := Rect2()
var _has_last_body := false
var _thread: Line2D
var _markers: Node2D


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


func add_ward(ward: EchoWard) -> void:
	_wards.append(ward)


func add_still(still: EchoStill) -> void:
	_stills.append(still)


func echoes() -> Array[Echo]:
	return _echoes


func _ready() -> void:
	if _shrines.is_empty():
		get_parent().remove_meta(META)
		set_physics_process(false)
		set_process(false)
		queue_free()
		return
	process_physics_priority = 100
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_player = GameManager.get_player()
	_hook = _player.get_node_or_null("GrapplingHook")
	_sprite = _player.get_node_or_null("AnimatedSprite2D")
	_player.player_death.connect(_on_player_death)
	for checkpoint in get_tree().get_nodes_in_group("checkpoints"):
		if get_parent().is_ancestor_of(checkpoint):
			_checkpoints.append(checkpoint)
			checkpoint.checkpoint_activated.connect(_on_checkpoint_activated)
	tape = EchoTape.new(_needed_ticks())
	_thread = Line2D.new()
	_thread.name = "Thread"
	_thread.texture = preload("res://assets/sprites/enemy/echo/echo_thread.svg")
	_thread.texture_mode = Line2D.LINE_TEXTURE_TILE
	_thread.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_thread.width = 2.0
	_thread.z_index = -1
	add_child(_thread)
	_markers = Node2D.new()
	_markers.name = "Markers"
	_markers.z_index = 50
	_markers.draw.connect(_draw_markers)
	add_child(_markers)


func _exit_tree() -> void:
	if _player != null and is_instance_valid(_player) and _player.player_death.is_connected(_on_player_death):
		_player.player_death.disconnect(_on_player_death)


func _physics_process(_delta: float) -> void:
	var started := Time.get_ticks_usec()
	_step()
	tick_usec = Time.get_ticks_usec() - started
	if not _echoes.is_empty():
		usec_total += tick_usec
		ticks_measured += 1


func _process(_delta: float) -> void:
	_markers.queue_redraw()


func is_live() -> bool:
	return is_instance_valid(_player) and not _player.is_dead and _player.visible \
			and _player.is_physics_processing() and _player.can_process()


func _step() -> void:
	if not is_live():
		return
	var respawned := _waiting_for_respawn
	_waiting_for_respawn = false
	var body := _player_rect()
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
		if shrine.phase == EchoShrine.Phase.ARMED and shrine.trigger_rect().intersects(sweep):
			_wake(shrine, clock, clock)
	if _recording():
		_record()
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
	_update_thread()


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
	var frames := _sprite.sprite_frames if _sprite != null else null
	for index in shrine.count:
		var echo: Echo = ECHO_SCENE.instantiate()
		add_child(echo)
		echo.setup(shrine, index, start, appear, frames)
		_echoes.append(echo)


func _end_tagged(ward: EchoWard, tick: int) -> void:
	for shrine in _shrines:
		if shrine.phase == EchoShrine.Phase.AWAKE and shrine.tag == ward.tag:
			shrine.end(tick)


func _recording() -> bool:
	for shrine in _shrines:
		if shrine.phase == EchoShrine.Phase.AWAKE:
			return true
	return false


func _record() -> void:
	var anim := _sprite.animation as String if _sprite != null else ""
	var frame := _sprite.frame if _sprite != null else 0
	var flip := _sprite.flip_h if _sprite != null else false
	var shown := _player.visible and not _player.is_dead
	tape.record(clock, _player.global_position, anim, frame, flip, shown, _line())


func _line() -> PackedVector2Array:
	if _hook != null and _hook.hooked:
		return _hook.get_rope_points()
	if _player.is_attached_to_rope:
		for node in get_tree().get_nodes_in_group(Rope.GROUP):
			var rope := node as Rope
			if rope != null and rope.is_held():
				var line := PackedVector2Array([Rope.hands_of(_player)])
				var bends := rope.bend_points()
				for i in range(bends.size() - 1, -1, -1):
					line.append(bends[i])
				line.append(rope.global_position)
				return line
	return PackedVector2Array()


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


func _player_rect() -> Rect2:
	var collision := _player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision == null or collision.shape == null:
		return Rect2(_player.global_position + Vector2(-7.0, -28.0), Vector2(14.0, 31.0))
	return collision.global_transform * collision.shape.get_rect()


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
	_thread.points = PackedVector2Array()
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
		if shrine.phase == EchoShrine.Phase.ARMED:
			continue
		if shrine.is_inside(latest):
			_wake(shrine, clock, clock + roundi(shrine.respawn_grace * Engine.physics_ticks_per_second))
		elif shrine.is_after(latest):
			shrine.finish()
		else:
			shrine.rearm()


func _update_thread() -> void:
	if _echoes.is_empty():
		if _thread.points.size() > 0:
			_thread.points = PackedVector2Array()
		return
	var from := clock
	var to := tape.last_tick
	for echo in _echoes:
		if echo.state != Echo.State.HIDDEN:
			from = mini(from, echo.tick)
			if echo.shrine.end_tick >= 0:
				to = mini(to, echo.shrine.end_tick)
	from = maxi(from, tape.oldest())
	var points := PackedVector2Array()
	var t := from
	while t <= to:
		points.append(tape.position_at(t) + Vector2(0.0, THREAD_HEIGHT))
		t += THREAD_STEP
	if to >= from and (to - from) % THREAD_STEP != 0:
		points.append(tape.position_at(to) + Vector2(0.0, THREAD_HEIGHT))
	_thread.points = points


func _draw_markers() -> void:
	if _echoes.is_empty():
		return
	var view := get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()
	var inner := view.grow(-MARKER_INSET)
	if inner.size.x <= 0.0 or inner.size.y <= 0.0:
		return
	for echo in _echoes:
		if echo.state == Echo.State.HIDDEN or echo.state == Echo.State.GONE:
			continue
		var target := echo.global_position + Vector2(0.0, THREAD_HEIGHT)
		if view.has_point(target):
			continue
		var at := target.clamp(inner.position, inner.end)
		var scale_back := 1.0 / get_viewport().get_canvas_transform().get_scale().x
		_markers.draw_set_transform(at, (target - at).angle(), Vector2.ONE * scale_back * 2.0)
		_markers.draw_texture(MARKER, -MARKER.get_size() / 2.0)
	_markers.draw_set_transform(Vector2.ZERO)
