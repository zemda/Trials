class_name LevelDoneArea
extends Area2D

signal area_level_completed

const CHECKER := preload("res://assets/shaders/checker_pattern.gdshader")
const RING := preload("res://assets/shaders/ring_of_power.gdshader")
const SURFACE := preload("res://assets/shaders/exit_surface.gdshader")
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
	_build(_color(), maxf(SMALLEST, SMALLEST * scale_factor))


func _color() -> Color:
	var kit := MapKit.of(self)
	if kit != null:
		return kit.exit_color
	var level := get_tree().current_scene
	return final_color if level != null and LevelCatalog.next_after(level.scene_file_path) == "" else normal_color


func _on_body_entered(body: Node2D) -> void:
	if body is Player and not body.is_dead:
		area_level_completed.emit()


## the frame's footprint in the level's space
func art_rect() -> Rect2:
	return Rect2(Vector2(-FRAME_SIZE.x / 2.0, ground - FRAME_SIZE.y), FRAME_SIZE)


func _build(color: Color, size: float) -> void:
	var art := $Art as Node2D
	art.position.y = ground
	var surface := $Art/Surface as Sprite2D
	var themed := surface.texture != null
	($Art/Frame as Sprite2D).visible = framed
	surface.visible = framed and themed
	var center := OPENING.get_center()
	art.add_child(_at(PortalVisual.glow(size * 2.0, color, 0.4), center))
	if surface.visible:
		surface.material = _surface_material(color)
		return
	if not themed:
		art.add_child(_at(_checker(color), center))
	art.add_child(_at(_ring(color), center))


func _at(item: Control, center: Vector2) -> Control:
	item.position += center
	return item


func _surface_material(color: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SURFACE
	material.set_shader_parameter("color", color)
	material.set_shader_parameter("noise", PortalVisual.noise(0.12))
	return material


func _checker(color: Color) -> ColorRect:
	return PortalVisual.panel("CheckerArea", OPENING.size, color, 0, CHECKER, {
		"color": color,
		"background_color": Color(color.r * 0.7, color.g * 0.7, color.b * 0.7, color.a),
		"checker_size": 12.0,
		"time_scale": 5.0,
		"alpha": 0.9,
	})


func _ring(color: Color) -> ColorRect:
	return PortalVisual.square("PowerRing", OPENING.size.y * 1.3, color, 1, RING, {
		"radius": 0.85,
		"thickness": 0.1,
		"color": color,
		"brightness": 3.0,
		"angular_speed": 1.5,
		"radial_speed": 0.7,
		"alpha": 1.0,
		"noise": PortalVisual.noise(0.1),
	})
