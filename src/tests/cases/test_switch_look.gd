extends TrapTest

const PLATE := preload("res://nodes/environment/world/switch/SwitchPlate.tscn")
const TARGET := preload("res://nodes/environment/world/switch/SwitchTarget.tscn")
const BRIDGE := preload("res://nodes/environment/world/switch/SwitchBridge.tscn")
const DEMO := "res://tests/fixtures/switch_demo.tscn"


func _arena() -> void:
	await arena_begin()
	box(Rect2(-300.0, 0.0, 800.0, 32.0))
	SwitchLink.bump()


func _switches() -> Array:
	return get_tree().get_nodes_in_group("switch_triggers") + get_tree().get_nodes_in_group("switch_driven")


func _freeze_enemies() -> void:
	for enemy in get_tree().get_nodes_in_group("Enemies"):
		enemy.process_mode = Node.PROCESS_MODE_DISABLED


func test_every_demo_channel_has_one_glyph_and_colour_at_both_ends() -> void:
	await load_level(DEMO)
	_freeze_enemies()
	var looks := {}
	for node: Node in _switches():
		var index := SwitchLink.index(node, node.symbol, node.channel)
		check(SwitchLink.glyph(node, node.symbol, node.channel) == SwitchLink.GLYPHS[index], "%s glyph follows its index" % node.name)
		check(SwitchLink.accent(node, node.symbol, node.channel) == SwitchLink.PALETTE[index], "%s colour follows its index" % node.name)
		if looks.has(node.channel):
			check(looks[node.channel] == index, "both ends of %s look the same" % node.channel)
		looks[node.channel] = index
	var distinct := {}
	for channel: String in looks:
		distinct[looks[channel]] = true
	check(looks.size() == 5 and distinct.size() == 5, "five channels, five looks: %s" % looks)
	check(looks["hound"] < looks["spit"] and looks["spit"] < looks["wisp"] and looks["wisp"] < looks["blast"] and looks["blast"] < looks["race"], "numbered left to right")


func test_demo_cables_run_from_trigger_to_housing_and_never_through_the_opening() -> void:
	await load_level(DEMO)
	_freeze_enemies()
	await physics_frames(3)
	var count := 0
	for trigger: Node in get_tree().get_nodes_in_group("switch_triggers"):
		for barrier: SwitchBarrier in get_tree().get_nodes_in_group("switch_driven"):
			if barrier.channel != trigger.channel:
				continue
			var lines := trigger.find_children("*", "Line2D", false, false)
			check(lines.size() == 1, "%s has one cable" % trigger.name)
			if lines.is_empty():
				continue
			var points: PackedVector2Array = lines[0].points
			count += 1
			check(points[0] == trigger.cable_start().round(), "%s cable starts at the trigger" % trigger.name)
			check(points[points.size() - 1] == barrier.cable_anchor().round(), "%s cable ends in the housing" % trigger.name)
			var keep_out := barrier.cable_keep_out()
			for i in points.size() - 1:
				var segment := Rect2(points[i], Vector2.ZERO).expand(points[i + 1]).grow(0.5)
				check(not keep_out.intersects(segment), "%s cable segment %d stays out of the opening" % [trigger.name, i])
				check(points[i].x == points[i + 1].x or points[i].y == points[i + 1].y, "%s cable runs straight" % trigger.name)
	check(count == 5, "five cables, got %d" % count)


func test_a_timed_cable_burns_down_and_the_bridge_flickers_in_the_last_second() -> void:
	await _arena()
	var target: SwitchTarget = add_trap(TARGET, Vector2(0.0, -40.0), {channel = "t", mode = 2, duration = 2.0})
	var bridge: SwitchBarrier = add_trap(BRIDGE, Vector2(40.0, -8.0), {channel = "t"})
	await step(2)
	var line: Line2D = target.find_children("*", "Line2D", false, false)[0]
	check(target.hit(&"hook"), "hooked")
	check(line.gradient == null and line.default_color == SwitchLink.accent(target, -1, "t"), "fully lit right after the hit")
	await step(40)
	check(line.gradient != null, "the fuse is burning")
	if line.gradient != null:
		check_near(line.gradient.offsets[1], 40.0 / 120.0, 0.02, "the unlit share matches the time spent")
	check(not target.is_urgent(), "not urgent with more than a second left")
	await step(30)
	check(target.is_urgent(), "urgent in the last second")
	var low := 1.0
	var high := 0.0
	for i in 8:
		await step(1)
		low = minf(low, bridge._body.self_modulate.a)
		high = maxf(high, bridge._body.self_modulate.a)
	check(high == 1.0 and low < 0.5, "the bridge flickers between %.2f and %.2f" % [low, high])
	await step(60)
	check(not target.is_on() and bridge._body.self_modulate.a == 1.0, "off again and steady")
	check(line.gradient == null and line.default_color == SwitchCables.OFF, "the cable is dark")
	await arena_end()


func test_a_held_plate_sinks_and_a_struck_target_flashes() -> void:
	await _arena()
	var plate: SwitchPlate = add_trap(PLATE, Vector2(100.0, 0.0), {channel = "p"})
	var target: SwitchTarget = add_trap(TARGET, Vector2(0.0, -40.0), {channel = "q", mode = 0})
	await step(2)
	check(plate._button.texture == SwitchPlate.BUTTON and plate._glyph.modulate == Color.WHITE, "a free plate stands up with a white glyph")
	hold_at(Vector2(100.0, 15.0))
	await step(2)
	check(plate._button.texture == SwitchPlate.BUTTON_DOWN and plate._glyph.modulate == SwitchLink.accent(plate, -1, "p"), "a held plate sinks and lights its glyph")
	release_hold()
	await place_player(Vector2(220.0, 15.0))
	await step(2)
	check(plate._button.texture == SwitchPlate.BUTTON, "it pops back up")
	target.hit(&"hook")
	check(target._ring.texture == SwitchTarget.STRUCK, "the hit flashes the target")
	await step(SwitchTarget.STRUCK_TICKS)
	check(target._ring.texture == SwitchTarget.RING and target._halo.visible, "the flash ends and the on rays stay")
	target.hit(&"hook")
	check(target._ring.texture == SwitchTarget.STRUCK and target.is_on(), "a hit inside the debounce still flashes without flipping")
	await arena_end()
