extends EchoTest

const WIDTH := 90
const SHRINE_X := 9
const INSIDE_X := 30
const WARD_X := 50
const AFTER_X := 60


func _map(shrine: String = "delay=1.0", marks: Dictionary = {}) -> String:
	var all := {3: "S", 5: "C", SHRINE_X: "E", INSIDE_X: "C", WARD_X: "e", AFTER_X: "C"}
	all.merge(marks, true)
	var wall := "#".repeat(WIDTH)
	var air := "#" + " ".repeat(WIDTH - 2) + "#"
	var floor_row := "#"
	for x in range(1, WIDTH - 1):
		floor_row += str(all.get(x, " "))
	floor_row += "#"
	var rows := [wall, "#" + " ".repeat(WIDTH - 3) + "F#", air, air, air, air, air, floor_row, wall, wall]
	return "name: Echo Rules\norigin: 0,-%d\nmap:\n%s\nobjects:\n@%d,-3 %s\n" % [rows.size(),
			"\n".join(rows), SHRINE_X, shrine]


func _x(cell: int) -> float:
	return cell * TILE_SIZE + TILE_SIZE / 2.0


func _run_to(x: float, limit := 400) -> int:
	return await run_until(func() -> bool: return player().global_position.x >= x or player().is_dead, limit, [&"move_right"])


func _respawn() -> void:
	await run_until(func() -> bool: return not player().is_dead and director().is_live(), 240)
	await wait(1)


func test_running_back_into_the_echo_kills() -> void:
	await open(_map("delay=1.0"), "rules_back")
	await _run_to(_x(SHRINE_X) + 120.0)
	var echo := echoes()[0]
	await run_until(func() -> bool: return deaths > 0, 200, [&"move_left"])
	check(deaths == 1, "running back into the echo kills")
	check(director().kills == 1, "the echo killed the player by touch")
	check(echoes().is_empty() and (not is_instance_valid(echo) or echo.is_gone()), "the echo disappears when the player dies")
	await _respawn()
	check(echoes().is_empty(), "no echo after the respawn before the shrine")
