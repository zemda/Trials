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


func test_chain_mount_draws_no_extra_block_and_stays_behind_the_player() -> void:
	var mount := (load("res://nodes/environment/shared/master_chain/mount/ChainMount.tscn") as PackedScene).instantiate() as Node2D
	check(mount.get_node_or_null("Block") == null, "the mount is a bracket, rod and anchor only")
	check(mount.show_behind_parent and not mount.z_as_relative and mount.z_index == 0, "the mount draws behind the player")
	mount.free()


func test_rope_hangs_from_a_full_mount() -> void:
	var rope := (load("res://nodes/environment/world/rope/Rope.tscn") as PackedScene).instantiate()
	var mount := rope.get_node("Mount") as ChainMount
	check(not mount.holder_only, "rope hangs from a full mount")
	rope.free()
