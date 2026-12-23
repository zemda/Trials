class_name SeenThing
extends RefCounted

const ZONE := 160.0
const SLACK := 4.0
const NOWHERE := Rect2(Vector2.INF, Vector2.ZERO)

static var _hazard_mask := PhysicsLayers.mask_of(PhysicsLayers.HAZARDS)

var bounds := NOWHERE
var awake := true

var _node: Node2D


func _init(node: Node2D) -> void:
	_node = node
	update()


func update() -> void:
	var layer := _node as TileMapLayer
	var area := _tiles_of(layer) if layer != null else ShapeBounds.of(_node as CollisionObject2D)
	bounds = area.grow(SLACK) if _is_seen(area.size) else NOWHERE


func _is_seen(size: Vector2) -> bool:
	var body := _node as CollisionObject2D
	if body is RigidBody2D and body.collision_layer == 0:
		return false
	return minf(size.x, size.y) < ZONE or (body != null and body.collision_layer & _hazard_mask != 0)


static func _tiles_of(layer: TileMapLayer) -> Rect2:
	var used := layer.get_used_rect()
	return layer.global_transform * Rect2(used.position * SolidGrid.TILE, used.size * SolidGrid.TILE)
