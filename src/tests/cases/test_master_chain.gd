extends TrialsTest

const CHAIN_SCENE := preload("res://nodes/environment/world/chain/Chain.tscn")
const ORIGIN := Vector2(-30000.0, -20000.0)


func test_building_a_chain_again_keeps_its_size_and_one_anchor() -> void:
	var chain: MasterChain = CHAIN_SCENE.instantiate()
	var count := chain.segment_count
	await _add(chain)
	check(chain.segment_count == count, "building the chain changed segment_count from %d to %d" % [count, chain.segment_count])
	chain.create_chain()
	await physics_frames(2)
	check(chain.segment_count == count, "building it again changed segment_count to %d" % chain.segment_count)
	check(chain.segments.size() == count + 1, "%d links and a hook make %d bodies" % [count, chain.segments.size()])
	var anchors := chain.find_children("*", "StaticBody2D", false, false).size()
	check(anchors == 1, "%d anchors after building twice" % anchors)
	chain.queue_free()


func test_a_chain_without_segment_settings_still_builds() -> void:
	var chain: MasterChain = CHAIN_SCENE.instantiate()
	chain.segment_settings_resource = null
	await _add(chain)
	check(chain.segments.size() == chain.segment_count + 1, "built %d bodies for %d links and a hook" % [chain.segments.size(), chain.segment_count])
	chain.queue_free()


func _add(chain: MasterChain) -> void:
	chain.position = ORIGIN
	add_child(chain)
	await physics_frames(2)
