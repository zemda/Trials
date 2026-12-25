extends "res://tests/routes/level17_deep_moves.gd"
## Level 17 "Cinderdeep"

const SLAM_SPEED := 680.0
const FALL_GRAVITY := 980.0
const BREATH_PULL := 2520.0

## column the current room starts at, the room moves count from it
var _room := 0.0


func _init() -> void:
	super("res://levels/level17/Level17.tscn")
	leg("to the span", _to_the_span)
	leg("span to the plate", _span_to_the_plate, Vector2(147.5, 14.0))
	new_leg("crossfire to the scale", _crossfire_to_the_scale, Vector2(247.5, 11.0))
	new_leg("keys", _keys_to_the_step, Vector2(460.5, 26.0))
	new_leg("lake to the console", _lake_to_the_console, Vector2(568.5, 26.0))
	new_leg("ceiling to the bellows", _ceiling_to_the_bellows, Vector2(906.5, 12.0))
	new_leg("chase to the drum", _chase_to_the_drum, Vector2(1157.5, 12.0))
	new_leg("the song", _song, Vector2(1352.5, 31.0))


func _to_the_span() -> bool:
	return await play_first_ledge() and await walk_on_to(52.5) and await play_staircase() and await walk_on_to(98.0) \
			and await play_well() and await walk_on_to(125.0) and await play_gate() and await walk_on_to(147.0) \
			and await walk_to_the_checkpoint()


func _span_to_the_plate() -> bool:
	return await play_span_to_pillar() and await play_span_to_ledge() and await walk_on_to(195.0) and await play_drop() \
			and await play_chimney_low() and await play_chimney_high() and await walk_on_to(219.0) \
			and await walk_on_to(222.0) and await play_heavy_plate() and await walk_to_the_checkpoint()


func _crossfire_to_the_scale() -> bool:
	return await play_tunnel() and await play_crossfire() and await walk_on_to(311.0) and await play_fire_walk() \
			and await hop_to_the_exit() and await _fold() and await _against() and await _valve() and await _scale() \
			and await stand_at(460.5)


func _keys_to_the_step() -> bool:
	return await _keys() and await walk_to_the_checkpoint()


func _lake_to_the_console() -> bool:
	return await _lake() and await _stones() and await _great() and await _wave() and await _comb() and await _console() \
			and await walk_to_the_checkpoint()


func _ceiling_to_the_bellows() -> bool:
	return await _upside() and await _pebble() and await _rope() and await _bellows() and await walk_to_the_checkpoint()


func _chase_to_the_drum() -> bool:
	return await _chase() and await _echo() and await _stone() and await _drum() and await walk_to_the_checkpoint()


func _fold() -> bool:
	_enter(351.0)
	hold(1)
	await until(func() -> bool: return not _grounded(), 200)
	await until(_grounded, 200)
	await stand_at(_room + 11.1)
	await _sync(_vent(13, 42), 0, 14)
	_up()
	hold(1)
	await wait(12)
	_up(false)
	await _fly(func(i: int) -> bool: return _grounded() and i > 20 and _y() < 20.0, 300)
	return _ends_on(17.0, 19.0, 28.0)


## slams down through the breath from one shelf to the next
func _against() -> bool:
	_enter(381.0)
	var breath := _vent(2, 42)
	await _sync(breath, breath.warn_ticks(), 20)
	var goals: Array[float] = [1.0, 3.9, 1.0, 3.9]
	var ways: Array[int] = [1, 1, -1, 1]
	for i in 4:
		var way := ways[i]
		var goal := goals[i]
		hold(way)
		await until(func() -> bool: return not _grounded(), 100)
		await until(func() -> bool: return absf(_x() - goal) < 0.4 or (_x() - goal) * way > 0.0, 40)
		hold(0)
		await _press_once(AbilityInputs.SLAM)
		await until(_grounded, 90)
		if interrupted():
			return fail("against the breath")
	hold(1)
	await until(func() -> bool: return _x() > 7.0, 100)
	return _ends_on(40.0, 6.0, 10.0)


func _valve() -> bool:
	_enter(391.0)
	var breath := _vent(8, 42)
	await _sync(breath, breath.warn_ticks() + breath.erupt_ticks(), 5)
	hold(1)
	await until(func() -> bool: return _x() > 10.0, 200)
	await stand_at(_room + 10.8)
	await _sync(breath, breath.warn_ticks(), -135)
	hold(1)
	await until(func() -> bool: return _x() > 20.7, 120)
	await wait(4)
	hold(0)
	await _press_once(AbilityInputs.RECALL)
	await wait(8)
	await until(func() -> bool:
		_seek(11.3)
		return absf(_x() - 11.3) < 0.3 and absf(player().velocity.x) < 60.0, 120)
	hold(0)
	await until(func() -> bool:
		var left := _ticks_to(breath, breath.warn_ticks())
		return left <= 14 or left > 250, 300)
	_up()
	hold(-1)
	await wait(20)
	_up(false)
	_up()
	await _fly(func(i: int) -> bool:
		_seek(8.5 if _y() > 24.0 else 17.0)
		if _y() < 23.0:
			_up(false)
		return _grounded() and i > 30, 200)
	return _ends_on(25.0, 12.0, 20.0)


func _scale() -> bool:
	_enter(417.0)
	hold(1)
	await _fly(func(_i: int) -> bool: return _grounded() and _y() > 28.0, 200)
	hold(-1)
	await _fly(func(_i: int) -> bool: return _grounded() and _y() > 33.0, 200)
	await _step_off_into(_vent(11, 42))
	await _fly(func(_i: int) -> bool: return _grounded() and _x() > 18.0, 260)
	if interrupted():
		return fail("the first scale")
	_up(false)
	await _fly(func(_i: int) -> bool: return _grounded() and _y() > 30.0, 260)
	hold(0)
	await _step_off_into(_vent(32, 42))
	await _fly(func(_i: int) -> bool:
		_up(_x() < 41.0)
		if _x() >= 41.0:
			_seek(43.5)
		return _grounded() and _x() > 39.0, 260)
	return _ends_on(25.0, 39.0, 48.0)


func _step_off_into(breath: Vent) -> void:
	if _ticks_to(breath, breath.warn_ticks()) < 80:
		await _sync(breath, breath.warn_ticks(), 20)
	hold(1)
	await until(func() -> bool: return not _grounded(), 200)
	await wait(10)
	_up()


## eight grates, each struck in its hiss
func _keys() -> bool:
	_enter(463.0)
	await stand_at(_room - 1.5)
	var first := _vent(4, 32)
	await _sync(first, first.warn_ticks(), -90)
	_up()
	hold(1)
	await wait(16)
	for i in 8:
		if not await _strike(_vent(13 * i + 4, 32), 33.0):
			return false
		hold(1)
		await until(func() -> bool: return player().velocity.y >= 0.0, 120)
	_up()
	await until(func() -> bool:
		_seek(105.0)
		return _grounded(), 240)
	return _ends_on(25.0, 104.0, 109.0)


func _lake() -> bool:
	_enter(567.0)
	hold(1)
	await until(func() -> bool: return _x() > 4.6, 100)
	_up()
	await _fly(func(_i: int) -> bool: return _grounded() and _x() > 52.0, 420)
	return _ends_on(35.0, 52.0, 66.0)


func _stones() -> bool:
	_enter(631.0)
	await stand_at(_room - 4.0)
	var breath := _vent(22, 42)
	await _sync(breath, breath.warn_ticks(), 20)
	hold(1)
	await until(func() -> bool: return _x() > -0.4, 100)
	_up()
	await _fly(func(_i: int) -> bool:
		var under_the_tooth := _x() > 32.0 and _x() < 36.5
		var into_the_last_breath := _x() > 85.0 and _x() < 93.0
		var over_the_ledge := _x() > 119.0 and _y() < 28.0
		_up(not under_the_tooth and not into_the_last_breath and not over_the_ledge)
		return _grounded() and _x() > 123.0, 900)
	return _ends_on(31.0, 123.0, 132.0)


func _great() -> bool:
	_enter(764.0)
	await _float_to(5.5)
	var breath := _vent(10, 43)
	await _sync(breath, breath.warn_ticks(), -10)
	_up()
	hold(1)
	await _fly(func(i: int) -> bool:
		_seek(13.2 if _y() > 29.0 else (8.0 if _y() > 17.0 else 27.0))
		if player().velocity.y > 60.0:
			_up()
		return _grounded() and i > 40, 420)
	return _ends_on(14.0, 20.0, 34.0)


## out on top of the running breaths, back below them under three teeth
func _wave() -> bool:
	_enter(785.0)
	await stand_at(_room + 4.0)
	var first := _vent(7, 17)
	await _sync(first, first.warn_ticks(), -10)
	hold(1)
	await until(func() -> bool: return _x() > 5.4, 100)
	_up()
	await _fly(func(_i: int) -> bool: return _x() > 72.6, 700)
	if interrupted():
		return fail("the wave on top")
	_up(false)
	await until(func() -> bool:
		_seek(75.0)
		return _grounded(), 200)
	await stand_at(_room + 74.5)
	var back := _vent(70, 33)
	await _sync(back, back.warn_ticks(), -10)
	hold(-1)
	await until(func() -> bool: return _x() < 72.6, 100)
	_up()
	await _fly(func(_i: int) -> bool:
		var fold := false
		for tooth: float in [54.0, 33.0, 12.0]:
			fold = fold or _x() < tooth + 8.0 and _x() > tooth + 1.0 and _y() < 26.6 - maxf(player().velocity.y, 0.0) / 250.0
		_up(not fold)
		return _x() < 4.6, 700)
	_up(false)
	await until(func() -> bool:
		_seek(3.0)
		return _grounded(), 200)
	return _ends_on(40.0, 0.0, 6.0)


func _comb() -> bool:
	_enter(785.0)
	for rim: float in [10.0, 19.0, 28.0, 52.0, 61.0, 70.0]:
		await _fly(func(_i: int) -> bool:
			hold(1)
			_up(_x() > 34.6 and _x() < 37.4)
			return _x() >= rim - 2.3 and _grounded(), 300)
		_up(false)
		await _press_once(AbilityInputs.DASH)
		await wait(9)
		if interrupted():
			return fail("the comb")
		hold(0)
		await wait(5)
	await stand_at(_room + 80.0)
	var lift := _vent(84, 43)
	await _sync(lift, lift.warn_ticks(), -8)
	hold(1)
	_up()
	await _fly(func(i: int) -> bool:
		_seek(84.5 if _y() > 29.6 else 91.0)
		_up(i < 12 or player().velocity.y >= 0.0)
		return _grounded() and _x() > 87.0, 260)
	_up(false)
	return _ends_on(30.0, 87.0, 96.0)


func _console() -> bool:
	_enter(872.0)
	await _float_to(8.5, 40.0)
	await _sync(_vent(11, 39), 0, 14)
	_up()
	await _fly(func(i: int) -> bool:
		if i < 24:
			hold(1)
		else:
			_seek(11.4 if _y() > 22.0 else 2.4)
		return _grounded() and _x() < 5.0 and _y() < 20.0, 240)
	if interrupted():
		return fail("the console's pedal")
	_up(false)
	await wait(4)
	hold(1)
	await until(func() -> bool: return _x() > 5.6, 60)
	_up()
	await _fly(func(i: int) -> bool:
		_seek(20.4)
		_up()
		return absf(_x() - 20.4) < 0.5 and i > 30 and _y() < 27.0, 300)
	_up(false)
	await _press_once(AbilityInputs.SLAM)
	await wait(20)
	_up()
	await _fly(func(_i: int) -> bool:
		_up()
		_seek(19.5)
		return _y() < 14.6 and absf(player().velocity.y) < 40.0, 300)
	if not await shoot(nearest("SwitchTarget", Vector2(_room + 34.0, 13.0)).global_position):
		return false
	await _fly(func(i: int) -> bool:
		if i == 40:
			_click(false)
		_up()
		_seek(19.5 if _y() > 9.6 else 42.0)
		return _grounded() and _x() > 22.0 and _y() < 12.0, 420)
	return _ends_on(11.0, 22.0, 40.0)


func _upside() -> bool:
	_enter(910.0)
	hold(1)
	_up(false)
	await until(func() -> bool: return _grounded() and _x() > 0.0, 400)
	await stand_at(_room + 1.0)
	var breath := _vent(9, 22)
	await _sync(breath, breath.warn_ticks(), 12)
	hold(1)
	await until(func() -> bool: return _x() > 5.0, 100)
	_up()
	await wait(10)
	await _fly(func(_i: int) -> bool:
		_up(_x() > 7.0 and _x() < 23.0 or _x() > 31.5)
		return _grounded() and _x() > 62.0, 420)
	return _ends_on(11.0, 62.0, 72.0)


func _pebble() -> bool:
	_enter(980.0)
	_up(false)
	await stand_at(_room + 1.0)
	var first := _vent(15, 39)
	await _sync(first, first.warn_ticks(), 0)
	hold(1)
	await _fly(func(_i: int) -> bool:
		_up(_x() > 24.0 and _x() < 30.6 and player().velocity.y > -20.0)
		return _grounded() and _x() > 28.0, 300)
	_up(false)
	if interrupted():
		return fail("the first swing")
	await stand_at(_room + 34.5)
	var second := _vent(50, 43)
	await _sync(second, second.warn_ticks(), 0)
	hold(1)
	await _fly(func(_i: int) -> bool:
		_up(_x() > 62.0 and player().velocity.y > -20.0)
		return _grounded() and _x() > 66.6, 400)
	return _ends_on(15.0, 66.0, 74.0)


func _rope() -> bool:
	_enter(1055.0)
	_up(false)
	await stand_at(_room - 7.0)
	hold(1)
	await until(func() -> bool: return _x() > 0.5, 100)
	if not await _hook_ring(16.0, 10.0):
		return false
	await _ride_the_hook(19.0)
	await until(func() -> bool:
		hold(1 if _x() < 20.5 else 0)
		return _grounded() and _x() > 18.0, 100)
	if interrupted():
		return fail("the first ring")
	hold(1)
	await until(func() -> bool: return _x() > 25.5, 60)
	if not await _hook_ring(41.0, 11.0):
		return false
	await _ride_the_hook(43.4)
	_up()
	await _fly(func(_i: int) -> bool:
		_up()
		_seek(45.5 if _y() > 10.6 else 52.0)
		return _grounded() and _x() > 48.5, 300)
	_up(false)
	return _ends_on(12.0, 48.0, 56.0)


## each shaft: thrown up, then through the place of the piston while it is down
func _bellows() -> bool:
	_enter(1110.0)
	await _float_to(7.5, 44.0)
	await stand_at(_room + 13.4)
	await _sync(_vent(16, 43), 0, 17)
	_up()
	var high: Array[bool] = [false]
	await _fly(func(i: int) -> bool:
		high[0] = high[0] or _y() < 11.5
		if i < 26:
			hold(1)
		else:
			_seek(29.0 if high[0] else 16.5)
		return _grounded() and _x() > 25.5, 420)
	if interrupted():
		return fail("the first piston")
	_up(false)
	hold(1)
	await until(func() -> bool: return _grounded() and _y() > 18.0, 100)
	await stand_at(_room + 30.8)
	await _float_to(33.0, 34.0)
	await _sync(_vent(35, 33), 0, 14)
	_up()
	high[0] = false
	await _fly(func(i: int) -> bool:
		high[0] = high[0] or _y() < 7.5
		if i < 14:
			hold(1)
		else:
			_seek(47.0 if high[0] else 35.5)
		_up(_y() > 14.0 or player().velocity.y >= 0.0)
		return _grounded() and (_x() > 43.0 or i > 60), 420)
	_up(false)
	return _ends_on(11.0, 43.0, 52.0)


func _chase() -> bool:
	_enter(1160.0)
	await _float_to(2.5, 43.0)
	await stand_at(_room + 9.0)
	var note := _vent(16, 42)
	await _sync(note, note.warn_ticks(), -110)
	hold(1)
	await until(func() -> bool: return _x() > 11.4, 60)
	_up()
	await wait(16)
	if not await _strike(note, 43.0):
		return false
	_up(false)
	hold(1)
	await until(func() -> bool: return player().velocity.y >= 0.0, 120)
	_up()
	await _fly(func(_i: int) -> bool:
		hold(1)
		return _grounded() and _x() > 21.5, 100)
	_up(false)
	await wait(1)
	await _fly(func(_i: int) -> bool:
		hold(1)
		_up(_x() > 43.8 and _x() < 49.0 or _x() > 63.8 and _x() < 69.0 or _x() > 77.0 and _x() < 79.4)
		return _x() > 93.0, 500)
	_up(false)
	return _ends_on(19.0, 93.0, 100.0)


func _echo() -> bool:
	_enter(1254.0)
	await _float_to(2.5, 43.0)
	await stand_at(_room + 8.0)
	var note := _vent(21, 42)
	await _sync(note, note.warn_ticks(), -110)
	hold(1)
	await until(func() -> bool: return _x() > 16.0, 60)
	_up()
	await wait(16)
	if not await _strike(note, 43.0):
		return false
	_up(false)
	await _fly(func(_i: int) -> bool:
		hold(-1)
		return _grounded() and _x() < 10.0, 140)
	await wait(2)
	hold(1)
	await _press_once(AbilityInputs.RECALL)
	_up()
	var dashed := false
	for i in 200:
		hold(1)
		if not dashed and player().velocity.y > -60.0 and _y() < 17.0:
			dashed = true
			await _press_once(AbilityInputs.DASH)
		await step()
		if interrupted() or _grounded() and i > 8 or _x() > 31.0:
			break
	_up(false)
	hold(0)
	await until(_grounded, 100)
	return _ends_on(18.0, 30.0, 38.0)


func _stone() -> bool:
	_enter(1290.0)
	await _float_to(1.5, 32.0)
	var struck: Array[int] = [0]
	_up()
	await _fly(func(i: int) -> bool:
		_up(i > 3)
		var goal := 7.5
		if struck[0] == 0 and _y() < 11.0:
			goal = 13.4
			if _x() > 12.6:
				struck[0] = i
		elif struck[0] > 0 and i - struck[0] > 110:
			goal = 21.0
		_seek(goal)
		return _grounded() and _x() > 18.0, 700)
	_up(false)
	if interrupted():
		return fail("under the stone")
	await _fly(func(i: int) -> bool:
		hold(1)
		_up(_x() < 24.0 and i % 40 < 16)
		return _grounded() and _x() > 26.6, 160)
	await stand_at(_room + 28.5)
	return _ends_on(14.0, 26.0, 31.0)


## three heavy plates, each slammed out of the breath beside it
func _drum() -> bool:
	_enter(1317.0)
	await stand_at(_room + 1.0)
	var breath := _vent(7, 43)
	await _sync(breath, breath.warn_ticks(), 0)
	hold(1)
	_up()
	for plate: Vector2 in [Vector2(8.5, 30), Vector2(16.5, 26), Vector2(25.5, 30)]:
		await _fly(func(i: int) -> bool:
			_seek(plate.x)
			_up(player().velocity.y >= 0.0 or i < 12)
			return absf(_x() - plate.x) < 0.8 and absf(player().velocity.x) < 90.0 and _y() < plate.y - 6.0 \
					and player().velocity.y > -200.0, 240)
		_up(false)
		await _press_once(AbilityInputs.SLAM)
		await until(_grounded, 60)
		await wait(8)
		if interrupted():
			return fail("the drum")
		if plate.x < 25.0:
			_up()
	await _fly(func(_i: int) -> bool:
		hold(1)
		return _x() > 34.0, 160)
	return _ends_on(30.0, 33.0, 37.0)


func _song() -> bool:
	_enter(1355.0)
	return await _song_note_and_wave() and await _song_comb_and_rope() and await _song_swings() and await _song_last_chord()


func _song_note_and_wave() -> bool:
	await stand_at(_room + 5.0)
	var note := _vent(13, 42)
	await _sync(note, note.warn_ticks(), -100)
	_up()
	hold(1)
	await wait(14)
	if not await _strike(note, 43.0):
		return false
	_up(false)
	await _fly(func(i: int) -> bool:
		hold(1 if i > 0 else 0)
		_up(player().velocity.y >= 0.0 and not (_x() > 35.0 and _x() < 38.0) and _x() < 56.0)
		return _grounded() and _x() > 57.0, 420)
	return not interrupted() or fail("the song's wave")


func _song_comb_and_rope() -> bool:
	for rim: float in [68.0, 76.0]:
		await until(func() -> bool:
			hold(1)
			return _x() >= rim - 2.2 and _grounded(), 200)
		await _press_once(AbilityInputs.DASH)
		await wait(9)
	if interrupted():
		return fail("the song's comb")
	hold(1)
	await until(func() -> bool: return _x() > 83.0, 100)
	if not await _hook_ring(99.0, 20.0):
		return false
	await _ride_the_hook(100.5)
	return not interrupted() or fail("the song's ring")


func _song_swings() -> bool:
	await _fly(func(_i: int) -> bool:
		var goal := 0.0
		for swing: float in [112.5, 129.5]:
			if _x() < swing - 0.6 or _x() < swing + 0.6 and player().velocity.y > 0.0:
				goal = swing
				break
		if goal > 0.0:
			_aim_dip(goal, 30.0)
		else:
			_seek(145.0)
			_up(player().velocity.y > -20.0 and _y() > 22.0)
		return _grounded() and _x() > 139.0, 400)
	return not interrupted() or fail("the song's swings")


## runs over the pit onto the plate, recalls back over the key and slams
func _song_last_chord() -> bool:
	_up(false)
	var key := _vent(156, 39)
	await stand_at(_room + 146.0)
	await _sync(key, key.warn_ticks(), -165)
	hold(1)
	await until(func() -> bool: return _x() > 149.6, 60)
	_up()
	await _fly(func(_i: int) -> bool:
		_up(_x() < 163.2)
		return _grounded() and _x() > 162.5, 200)
	_up(false)
	await until(func() -> bool: return _x() > 167.6, 60)
	await wait(3)
	hold(0)
	await _press_once(AbilityInputs.RECALL)
	await wait(5)
	await _press_once(AbilityInputs.SLAM)
	await _fly(func(_i: int) -> bool: return player().velocity.y < -300.0, 120)
	await _fly(func(_i: int) -> bool:
		_seek(156.5 if _y() > 10.0 else 172.0)
		_up(player().velocity.y >= 0.0)
		return _grounded() and _x() > 162.0, 300)
	hold(1)
	await until(func() -> bool: return level.is_completed(), 120)
	return level.is_completed() or fail("the last chord")


## every room starts with the keys let go, its moves count from `column`
func _enter(column: float) -> void:
	_room = column
	hold(0)
	_up(false)


## the grates are timed to a press that comes between two ticks and is held for two
func _press_once(action: StringName) -> void:
	await between_ticks()
	press(action)
	await wait(2)
	release(action)


func _x() -> float:
	return cell().x - _room


func _y() -> float:
	return cell().y


func _grounded() -> bool:
	return player().is_on_floor()


func _ends_on(row: float, from_x: float, to_x: float) -> bool:
	return not interrupted() and (landed_on(row, _room + from_x, _room + to_x) or fail("came down off the mark"))


func _vent(column: float, row: float) -> Vent:
	return vent_at(_room + column + 0.5, row)


func _ticks_to(vent: Vent, beat: int) -> int:
	return posmod(beat - vent_beat(vent), vent.period_ticks())


## waits for the vent's next `beat`, `delay` ticks later or earlier
func _sync(vent: Vent, beat: int, delay: int) -> void:
	var left := _ticks_to(vent, beat) + delay
	while left < 0:
		left += vent.period_ticks()
	await wait(left)


func _up(on := true) -> void:
	if on:
		press("move_up")
	else:
		release("move_up")


## steers over the column and settles there, also with the cloak open
func _seek(column: float) -> void:
	var want := clampf((column - _x()) * 64.0, -200.0, 200.0)
	var vx := player().velocity.x
	hold(0 if absf(want - vx) < 14.0 else int(signf(want - vx)))


## steps while `steers` flies him, until it says he is there
func _fly(steers: Callable, max_frames: int) -> void:
	for i in max_frames:
		if steers.call(i) or interrupted():
			return
		await step()


## leaves a ledge, falls closed and opens the cloak above the floor
func _float_to(column: float, floor_row := 0.0) -> void:
	hold(1)
	await until(func() -> bool: return not _grounded(), 200)
	await wait(7)
	_up()
	await _fly(func(_i: int) -> bool:
		_seek(column)
		_up(floor_row == 0.0 or absf(_x() - column) > 0.6 and player().velocity.y < 80.0 \
				or _y() > floor_row - 3.0 - maxf(player().velocity.y, 0.0) / 90.0)
		return _grounded(), 600)
	_up(false)
	await stand_at(_room + column)


## hovers over the grate, slams so that he lands just before the breath and is thrown
func _strike(vent: Vent, floor_row: float, margin := 10) -> bool:
	var column := vent.global_position.x / T - _room
	_up()
	for i in 500:
		_seek(column)
		await step()
		if interrupted():
			return fail("died over the grate")
		var fall := 6.0 + (floor_row - _y()) * T / SLAM_SPEED * 60.0
		var left := _ticks_to(vent, vent.warn_ticks())
		if player().velocity.y >= 0.0 and left <= fall + margin and left > fall and absf(_x() - column) < vent.width * 0.5:
			break
	_up(false)
	hold(0)
	await _press_once(AbilityInputs.SLAM)
	for i in 120:
		await step()
		if interrupted():
			return fail("died on the grate")
		if player().velocity.y < -300.0:
			return true
	return fail("the grate did not throw him")


func _hook_ring(column: float, row: float) -> bool:
	var want := Vector2(_room + column + 0.5, row + 0.2) * T
	var ring: Node2D = null
	for node: Node2D in get_tree().get_nodes_in_group("Hookable"):
		if ring == null or node.global_position.distance_to(want) < ring.global_position.distance_to(want):
			ring = node
	return await shoot(ring.global_position)


func _ride_the_hook(to_column: float) -> void:
	hold(1)
	await _fly(func(_i: int) -> bool: return _x() > to_column, 170)
	await let_go()


## seconds until the closed cloak is deepest in a breath whose top lies on `top_row`
func _dip_time(top_row: float) -> float:
	var vy := player().velocity.y
	var gap := (top_row - _y()) * T
	if gap <= 0.0:
		if vy >= 0.0:
			return vy / BREATH_PULL
		var out := sqrt(vy * vy - 2.0 * BREATH_PULL * gap)
		return (out + vy) / BREATH_PULL + 2.0 * out / FALL_GRAVITY + out / BREATH_PULL
	var hit := sqrt(maxf(vy * vy + 2.0 * FALL_GRAVITY * gap, 0.0))
	return (hit - vy) / FALL_GRAVITY + hit / BREATH_PULL


## steers so that the deepest point falls on the column
func _aim_dip(column: float, top_row: float) -> void:
	var left := maxf(_dip_time(top_row), 0.02)
	var want := clampf((column - _x()) * T / left, -220.0, 220.0)
	var vx := player().velocity.x
	hold(0 if absf(want - vx) < 8.0 else int(signf(want - vx)))
