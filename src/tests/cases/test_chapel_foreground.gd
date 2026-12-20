extends TrialsTest

const COLUMN := "res://levels/depth/foreground/chapel_column.tscn"
const ARCH := "res://levels/depth/foreground/chapel_arch.tscn"
const LEVELS: Array[String] = [
	"res://levels/level01/Level01.tscn",
	"res://levels/level04/Level04.tscn",
	"res://levels/level07/Level07.tscn",
]


func _count(path: String, scene: String) -> int:
	var level := (load(path) as PackedScene).instantiate()
	(level.get_node("Background") as Background).map_theme = ThemeFiles.named("pale_chapel")
	DepthSpawner.spawn(level)
	get_tree().root.add_child(level)
	(level.get_node("Depth") as DepthDressing).quality_override = DepthQuality.FULL
	await physics_frames(400)
	var pieces := level.get_node("Depth/ForegroundSet").find_children("*", "ForegroundFade", true, false)
	var found := pieces.filter(func(p: Node) -> bool: return p.scene_file_path == scene).size()
	level.queue_free()
	await physics_frames(2)
	return found


func test_chapel_set_places_columns_and_arches() -> void:
	var columns := 0
	var arches := 0
	for path in LEVELS:
		columns += await _count(path, COLUMN)
		arches += await _count(path, ARCH)
	metric("chapel_columns", columns)
	metric("chapel_arches", arches)
	check(columns > 0, "columns stand on the ground")
	check(arches > 0, "arches hang from the ceilings")
