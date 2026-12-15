extends HoundTest

const LEVEL := "res://tests/fixtures/switch_demo.tscn"
const TICKS := 900


func _at(col: int, row: int) -> Vector2:
	return Vector2((col + 0.5) * 16.0, (row - 12 + 0.5) * 16.0)


func _gate(channel: StringName) -> SwitchBarrier:
	for node in get_tree().get_nodes_in_group("switch_driven"):
		if node is SwitchBarrier and node.channel == channel:
			return node
	return null


func _room(channel: StringName, col: int) -> int:
	await load_level(LEVEL)
	calm_player()
	GameManager.place_player_in_level(_at(col, 9), true)
	var gate := _gate(channel)
	for tick in TICKS:
		await get_tree().physics_frame
		if gate.is_open():
			return tick
	return -1


func test_the_hound_opens_its_gate() -> void:
	check(await _room(&"hound", 3) >= 0, "a hound running at the player opens the gate")


func test_the_assassin_opens_its_gate() -> void:
	check(await _room(&"blast", 90) >= 0, "an assassin blast opens the gate")
