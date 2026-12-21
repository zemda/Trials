class_name LevelDoneArea
extends Area2D

signal area_level_completed

const CHECKER := preload("res://assets/shaders/checker_pattern.gdshader")
const RING := preload("res://assets/shaders/ring_of_power.gdshader")
const SMALLEST := 60.0
const FRAME_SIZE := Vector2(40.0, 46.0)
const OPENING := Rect2(-12.0, -40.0, 24.0, 34.0)

@export_range(0.1, 10.0) var scale_factor: float = 1.0
@export var normal_color: Color = Color(0.3, 0.7, 1.0, 1.0)
## how far below the origin the floor is, the frame stands there
@export var ground := 8.0
## off for exits hanging in open air
@export var framed := true
@export var final_color: Color = Color(0.3, 1.0, 0.3, 1.0)


func _ready() -> void:
	add_to_group("level_exit")
	body_entered.connect(_on_body_entered)
	var level := get_tree().current_scene
	var is_final := level != null and LevelCatalog.next_after(level.scene_file_path) == ""
	_build(final_color if is_final else normal_color, maxf(SMALLEST, SMALLEST * scale_factor))


func _on_body_entered(body: Node2D) -> void:
	if body is Player and not body.is_dead:
		area_level_completed.emit()


## the frame's footprint in the level's space
func art_rect() -> Rect2:
	return Rect2(Vector2(-FRAME_SIZE.x / 2.0, ground - FRAME_SIZE.y), FRAME_SIZE)


func _build(color: Color, size: float) -> void:
	var art := $Art as Node2D
	art.position.y = ground
	($Art/Frame as Sprite2D).visible = framed
	var center := OPENING.get_center()
	var glow := PortalVisual.glow(size * 2.0, color, 0.4)
	glow.position += center
	art.add_child(glow)
	var checker := PortalVisual.panel("CheckerArea", OPENING.size, color, 0, CHECKER, {
		"color": color,
		"background_color": Color(color.r * 0.7, color.g * 0.7, color.b * 0.7, color.a),
		"checker_size": 12.0,
		"time_scale": 5.0,
		"alpha": 0.9,
	})
	checker.position += center
	art.add_child(checker)
	var ring := PortalVisual.square("PowerRing", OPENING.size.y * 1.3, color, 1, RING, {
		"radius": 0.85,
		"thickness": 0.08,
		"color": color,
		"brightness": 2.0,
		"angular_speed": 1.5,
		"radial_speed": 0.7,
		"alpha": 1.0,
		"noise": PortalVisual.noise(0.1),
	})
	ring.position += center
	art.add_child(ring)
