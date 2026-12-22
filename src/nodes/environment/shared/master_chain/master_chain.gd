class_name MasterChain
extends Node2D

# solid chains sit on the Rope physics layer
const SOLID_LAYER := 32
const LINK_KEY := &"chain_link"

@export var segment_scene: PackedScene
@export var hook: PackedScene
@export var segment_settings_resource: SegmentData
@export var hook_settings_resource: SegmentData
@export_range(1, 20) var segment_count: int = 5
@export_range(1.0, 100.0) var segment_spacing: float = 6.0

var segments: Array[ChainSegment] = []

var _anchor: StaticBody2D = null


func create_chain() -> void:
	for segment in segments:
		segment.queue_free()
	segments.clear()
	if _anchor != null:
		_anchor.queue_free()
	_anchor = _new_anchor()
	add_child(_anchor)

	var tint := link_tint()
	var previous: PhysicsBody2D = _anchor
	for i in segment_count + 1:
		var is_hook := i == segment_count
		var segment := (hook if is_hook else segment_scene).instantiate() as ChainSegment
		segment.settings_resource = hook_settings_resource if is_hook else segment_settings_resource
		segment.modulate = tint
		var link := segment.get_node("Sprite2D") as Sprite2D
		link.texture = MapKit.texture_for(self, LINK_KEY, link.texture)
		segment.position = Vector2(0, i * segment_spacing)
		segments.append(segment)
		add_child(segment)
		segment.add_child(_pin(previous, segment))
		previous = segment


func link_tint() -> Color:
	var solid := segment_settings_resource != null and segment_settings_resource.collision_layer == SOLID_LAYER
	var kit := MapKit.of(self)
	if kit == null:
		return Color.SLATE_GRAY if solid else Color.LIGHT_SKY_BLUE
	return kit.edge_color().darkened(0.55 if solid else 0.2)


static func _new_anchor() -> StaticBody2D:
	var shape := CircleShape2D.new()
	shape.radius = 2.0
	var collision := CollisionShape2D.new()
	collision.shape = shape
	var anchor := StaticBody2D.new()
	anchor.collision_layer = 0
	anchor.collision_mask = 0
	anchor.add_child(collision)
	return anchor


static func _pin(a: PhysicsBody2D, b: PhysicsBody2D) -> PinJoint2D:
	var joint := PinJoint2D.new()
	joint.softness = 0.0
	joint.bias = 0.15
	joint.node_a = a.get_path()
	joint.node_b = b.get_path()
	return joint
