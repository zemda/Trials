class_name EndScreenFixture
extends RefCounted

const TIMES: Array[float] = [31.22, 48.91, 72.4, 55.13, 96.38, 64.02, 88.75, 121.5]
const BESTS: Array[float] = [29.8, 52.0, 0.0, 61.7, 90.1, 70.33, 88.75, 130.0]
const DEATHS: Array[int] = [0, 3, 7, 1, 12, 4, 9, 23]
const RUN_BEST_MARGIN := 12.5


static func full_run() -> RunSession:
	return _played(RunSession.full_run())


static func long_run(levels: int) -> RunSession:
	var route := PackedStringArray()
	for i in levels:
		route.append(LevelCatalog.levels[i % LevelCatalog.levels.size()].path)
	var session := _played(RunSession.new(RunSession.Mode.FULL_RUN, route))
	session.mark_unranked(RunSession.EDITOR_REASON)
	return session


static func editor_run() -> RunSession:
	return _played(RunSession.editor_run(LevelCatalog.first()))


static func single_level() -> RunSession:
	var path := LevelCatalog.levels[2].path
	var session := RunSession.single_level(path)
	session.record.add_death()
	session.record.add_level(path, 44.4, 40.0)
	session.record.set_run_time(44.4, 0.0)
	return session


static func open(tree: SceneTree, session: RunSession) -> EndScreen:
	while SceneChanger.is_changing_scene():
		await tree.process_frame
	GameManager.get_player()
	GameManager.session = session
	SceneChanger.goto_scene(SceneManager.EndScreenPath)
	await SceneChanger.scene_loaded
	return tree.current_scene as EndScreen


static func _played(session: RunSession) -> RunSession:
	var run_time := 0.0
	for i in session.route.size():
		# the acts of a level share its row
		if LevelCatalog.level_of(session.route[i]) != session.route[i]:
			continue
		var time: float = TIMES[i % TIMES.size()]
		for death in DEATHS[i % DEATHS.size()]:
			session.record.add_death()
		session.record.add_level(session.route[i], time, BESTS[i % BESTS.size()])
		run_time += time
	session.record.set_run_time(run_time, run_time + RUN_BEST_MARGIN)
	return session
