class_name ShortWay
extends Node2D

@export var closed: CanvasItem
@export var open: Node2D
@export var out: Threshold


func _ready() -> void:
	var scene := LevelManager.of(self).scene_file_path
	var is_known := GameManager.progress.has_seen_epilogue(LevelCatalog.level_of(scene))
	closed.visible = not is_known
	open.visible = is_known
	if is_known:
		out.area_level_completed.connect(_leave)
	else:
		out.queue_free()


func _leave() -> void:
	GameManager.session.leaves_epilogue = true
