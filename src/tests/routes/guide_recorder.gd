class_name GuideRecorder
extends Node
## plays each route a leg at a time from a respawn and saves what the player did as the level's guide

## the hook only leaves the hand on the tick after the click
const SHOT_GRACE := 0.05

var _session := TestSession.new()
var _route: LevelRoute
var _leg: GuideLeg
var _recorder: PartRecorder
var _ropes: Array[Node] = []
var _ticks := 0
var _ticks_per_sample := roundi(Engine.physics_ticks_per_second / GhostRecorder.SAMPLE_RATE)


func _ready() -> void:
	var only := OS.get_cmdline_user_args()
	var failed := 0
	for scene in LevelCatalog.scenes():
		var route := LevelRoute.for_level(scene)
		if route == null or (not only.is_empty() and not scene.get_file().get_basename() in only):
			continue
		route.session = _session
		add_child(route)
		var guide := await record(route)
		route.queue_free()
		if guide == null:
			failed += 1
			continue
		var path := Guide.path_for(scene)
		ResourceSaver.save(guide, path, ResourceSaver.FLAG_COMPRESS)
		print("GUIDE %s: %d legs" % [path, guide.legs.size()])
		if store_level_facts(LevelCatalog.find(scene)) != OK:
			failed += 1
	_session.free()
	get_tree().quit(1 if failed > 0 else 0)


## zero while one of its guides is missing
static func clean_run_of(level: LevelInfo) -> int:
	var total := 0.0
	for scene in level.timed_scenes():
		var path := Guide.path_for(scene)
		if not ResourceLoader.exists(path):
			return 0
		# the cache still holds what was there before a recording
		total += (ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as Guide).duration()
	return floori(total)


static func store_level_facts(level: LevelInfo) -> Error:
	level.clean_run = clean_run_of(level)
	var course := LevelCourse.of(level)
	if level.course != "" and level.course != course:
		print("COURSE %s: %s replaces %s. Add the seconds to older_courses for \"%s\", for \"\" and for every older one" % [level.title, course, level.course, level.course])
	level.course = course
	print("CLEAN %s: %d s, course %s" % [level.title, level.clean_run, level.course])
	var file: Resource = LevelCatalog.LIST if level.resource_path.contains("::") else level
	return ResourceSaver.save(file)


func record(route: LevelRoute) -> Guide:
	var guide := Guide.new()
	for index in route.leg_count():
		var leg := await _record_leg(route, index)
		if leg == null:
			print("GUIDE %s %s: never cleared" % [route.level_path.get_file(), route.leg_name(index)])
			return null
		guide.legs.append(leg)
	return guide


func _record_leg(route: LevelRoute, index: int) -> GuideLeg:
	for tries in route.retry_limit + 1:
		await route.begin()
		if index > 0:
			await route.respawn_at(index)
		_start(route, index)
		var cleared := await route.attempt(index, tries)
		var leg := _leg
		_leg = null
		leg.recording = _recorder.take().pack()
		_close_shot(leg, leg.duration())
		leg.ends_in_exit = cleared and index == route.leg_count() - 1
		if cleared:
			return leg
	return null


func _start(route: LevelRoute, index: int) -> void:
	_route = route
	var from := route.start_of(index)
	_leg = GuideLeg.new()
	_leg.name = route.leg_name(index)
	_leg.origin = from.global_position if from else route.level.player_start_point.global_position
	_recorder = PartRecorder.new(route.player(), route.level)
	_recorder.begin(0.0, float(_ticks_per_sample) / Engine.physics_ticks_per_second)
	_ropes = route.all_of("Rope")
	_ticks = 0


func _physics_process(_delta: float) -> void:
	if _leg == null or not is_instance_valid(_route.level) or _route.level.is_completed():
		return
	var t := float(_ticks) / Engine.physics_ticks_per_second
	var player := _route.player()
	if Input.is_action_just_pressed("grapple"):
		_close_shot(_leg, t)
		_leg.shot_times.append(t)
		_leg.shot_targets.append(player.get_global_mouse_position())
		_leg.shot_ends.append(INF)
	if not _is_line_out(player) and not _leg.shot_times.is_empty() and t >= _leg.shot_times[-1] + SHOT_GRACE:
		_close_shot(_leg, t)
	if _ticks % _ticks_per_sample == 0:
		_recorder.sample()
	_ticks += 1


func _is_line_out(player: Player) -> bool:
	return (player.get_node("GrapplingHook") as GrapplingHook).is_hooked() \
			or get_tree().get_nodes_in_group("grapple_anchor").any(func(anchor: Node) -> bool: return not anchor.is_queued_for_deletion()) \
			or _ropes.any(func(rope: Rope) -> bool: return rope.is_held())


func _close_shot(leg: GuideLeg, at: float) -> void:
	if not leg.shot_ends.is_empty() and leg.shot_ends[-1] == INF:
		leg.shot_ends[-1] = at
