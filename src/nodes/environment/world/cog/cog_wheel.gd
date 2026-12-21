class_name CogWheel
extends AnimatableBody2D

const HUB_KIT_KEY: StringName = &"cog_hub"
const TOOTH_KIT_KEY: StringName = &"cog_tooth"
const HUB: Texture2D = preload("res://assets/sprites/world/cog/cog_hub.svg")
const TOOTH: Texture2D = preload("res://assets/sprites/world/cog/cog_tooth.svg")
const TOOTH_HEIGHT := 10.0
const TOOTH_SINK := 2.0
const TOOTH_BASE := 7.0
const TOOTH_TIP := 4.5
const HUB_SEGMENTS := 48

@onready var _hub: Polygon2D = $Hub


func build(radius: float, teeth: int) -> void:
	var points := PackedVector2Array()
	for i in HUB_SEGMENTS:
		points.append(Vector2.from_angle(TAU * i / HUB_SEGMENTS) * radius)
	_hub.polygon = points
	_hub.texture = MapKit.texture_for(self, HUB_KIT_KEY, HUB)
	var hub_shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	hub_shape.shape = circle
	add_child(hub_shape)
	var tooth_art := MapKit.texture_for(self, TOOTH_KIT_KEY, TOOTH)
	for i in teeth:
		var angle := TAU * i / teeth
		var spot := Vector2.from_angle(angle) * (radius - TOOTH_SINK + (TOOTH_HEIGHT + TOOTH_SINK) / 2.0)
		var sprite := Sprite2D.new()
		sprite.texture = tooth_art
		sprite.position = spot
		sprite.rotation = angle + PI / 2.0
		add_child(sprite)
		var shape := CollisionShape2D.new()
		var tooth := ConvexPolygonShape2D.new()
		var half := (TOOTH_HEIGHT + TOOTH_SINK) / 2.0
		tooth.points = PackedVector2Array([
			Vector2(-TOOTH_BASE, half), Vector2(TOOTH_BASE, half),
			Vector2(TOOTH_TIP, -half), Vector2(-TOOTH_TIP, -half)])
		shape.shape = tooth
		shape.position = spot
		shape.rotation = angle + PI / 2.0
		add_child(shape)
