class_name DepthSpawner
extends RefCounted

const DEPTH_NODE := &"Depth"
const FOREGROUND_NODE := &"ForegroundSet"


## adds the depth dressing of the level's map theme, a level with a Depth of its own keeps it
static func spawn(level: Node2D) -> void:
	var background := level.get_node_or_null("Background") as Background
	if background == null or level.has_node(NodePath(DEPTH_NODE)) or background.map_theme.depth_scene == null:
		return
	var depth := background.map_theme.depth_scene.instantiate()
	depth.name = DEPTH_NODE
	level.add_child(depth)
	if background.map_theme.foreground != null:
		var foreground := background.map_theme.foreground.instantiate()
		foreground.name = FOREGROUND_NODE
		depth.add_child(foreground)
