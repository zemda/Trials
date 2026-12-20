extends TrialsTest

const HANGERS: Array[String] = [
	"res://levels/depth/props/chain.tscn",
	"res://levels/depth/props/ossuary_chain.tscn",
]


func test_depth_chains_take_the_kit_chain_art_darkened() -> void:
	for path in HANGERS:
		var hanger := (load(path) as PackedScene).instantiate() as Hanger
		check(hanger.kit_key == &"chain_link", "%s uses the kit chain" % path)
		check(hanger.shade.v < 1.0, "%s is darkened for the distance" % path)
		hanger.free()


func test_open_chain_mount_has_a_block_behind_the_cap() -> void:
	var mount := (load("res://nodes/environment/shared/master_chain/mount/ChainMount.tscn") as PackedScene).instantiate()
	var block := mount.get_node("Block") as Sprite2D
	check(block.show_behind_parent and not block.visible, "block hides until the chain hangs in the open")
	mount.free()


func test_rope_hangs_from_a_mount_only_in_the_open() -> void:
	var rope := (load("res://nodes/environment/world/rope/Rope.tscn") as PackedScene).instantiate()
	var mount := rope.get_node("Mount") as ChainMount
	check(mount.only_open, "rope mount stays hidden under a ceiling")
	rope.free()
