class_name Shade
extends Node2D
## a pale copy of the player that moves where a mirror through this node would show them

const KIT_KEY: StringName = &"shade_mark"
const HAZARD_LAYER := 4
const TILE := 16.0
const BODY := Vector2(14.0, 31.0)
const BODY_CENTRE := Vector2(0.0, -13.0)
const PRESSERS: StringName = &"plate_pressers"
const SILVER: ShaderMaterial = preload("res://assets/shaders/silver_material.tres")
const MARK: Texture2D = preload("res://assets/sprites/world/shade/mark.svg")
const AXIS := Color(0.78, 0.84, 0.95, 0.22)
const UPRIGHT := 0
const LEVEL := 1

## the room in tiles, centred on the axis and standing on the cell's bottom edge, a level axis centres it both ways
@export var size: Vector2i = Vector2i(32, 7)
## which half of the room the shade walks in and whose hazards are drawn in silver, 1 right or below and -1 left or above
@export_enum("Left:-1", "Right:1") var shade_side: int = 1
## a level axis runs through the middle of the tile under the mark, the shade hangs upside down beneath it
@export_enum("Upright", "Level") var axis: int = 0
## touching the shade kills like a hazard does
@export var kills_on_touch := true

var _player: Player
var _active := false

@onready var _view: ShadeView = $View
@onready var _hurt: Area2D = $Hurt


func _ready() -> void:
	process_physics_priority = 10
	add_to_group(PRESSERS)
	_player = get_tree().get_first_node_in_group("Player")
	_hurt.area_entered.connect(_on_hazard_touched)
	_hurt.monitoring = false
	if axis == LEVEL:
		_hurt.scale.y = -1.0
		_view.mirror(Transform2D(0.0, Vector2(1.0, -1.0), 0.0, Vector2(0.0, 2.0 * axis_y())))
	var mark := Sprite2D.new()
	mark.texture = MapKit.texture_for(self, KIT_KEY, MARK)
	mark.position = Vector2(0.0, -16.0)
	mark.z_index = -1
	add_child(mark)
	_silver_hazards.call_deferred()


func _physics_process(_delta: float) -> void:
	var on := _player != null and not _player.is_dead and room().has_point(_player.global_position + Vector2(0.0, -1.0))
	if on != _active:
		_active = on
		_hurt.set_deferred("monitoring", on)
		if not on:
			_view.hide_pose()
	if not _active:
		return
	var spot := spot_of(_player.global_position)
	_hurt.global_position = spot
	if axis == LEVEL:
		_view.show_pose(_player.global_position, _player.animated_sprite_2d.flip_h, RigStateCodec.pack_player(_player), _player.animated_sprite_2d)
	else:
		_view.show_pose(spot, not _player.animated_sprite_2d.flip_h, RigStateCodec.mirrored(RigStateCodec.pack_player(_player)), _player.animated_sprite_2d)
	if kills_on_touch and body_rect().intersects(Rect2(_player.global_position + BODY_CENTRE - BODY / 2.0, BODY)):
		_player.die()


func view() -> ShadeView:
	return _view


func room() -> Rect2:
	var extent := Vector2(size) * TILE
	var lift := extent.y if axis == UPRIGHT else extent.y / 2.0
	return Rect2(global_position + Vector2(-extent.x / 2.0, -lift), extent)


func axis_y() -> float:
	return global_position.y + TILE / 2.0


func spot_of(player_position: Vector2) -> Vector2:
	if axis == LEVEL:
		return Vector2(player_position.x, 2.0 * axis_y() - player_position.y)
	return Vector2(2.0 * global_position.x - player_position.x, player_position.y)


func is_active() -> bool:
	return _active


func body_rect() -> Rect2:
	return Rect2(_hurt.global_position + BODY_CENTRE * _hurt.scale - BODY / 2.0, BODY)


func press_rect() -> Rect2:
	return body_rect() if _active else Rect2()


func _on_hazard_touched(_area: Area2D) -> void:
	if _active and not _player.is_dead:
		_player.die()


func _silver_hazards() -> void:
	var half := room()
	if axis == LEVEL:
		half.size.y /= 2.0
		half.position.y = axis_y() if shade_side > 0 else axis_y() - half.size.y
	else:
		half.size.x /= 2.0
		half.position.x = global_position.x if shade_side > 0 else global_position.x - half.size.x
	for node in get_tree().get_nodes_in_group("hazards"):
		var hazard := node as Area2D
		if hazard != null and _spans(half, hazard.global_position):
			_paint_silver(hazard.get_parent())


func _spans(half: Rect2, point: Vector2) -> bool:
	if axis == LEVEL:
		return point.y >= half.position.y and point.y <= half.end.y
	return point.x >= half.position.x and point.x <= half.end.x


func _paint_silver(node: Node) -> void:
	for child in node.get_children():
		var item := child as CanvasItem
		if item != null and (item is Sprite2D or item is AnimatedSprite2D):
			item.material = SILVER
		_paint_silver(child)


func _draw() -> void:
	var extent := Vector2(size) * TILE
	if axis == LEVEL:
		draw_dashed_line(Vector2(-extent.x / 2.0, TILE / 2.0), Vector2(extent.x / 2.0, TILE / 2.0), AXIS, 1.0, 4.0)
	else:
		draw_dashed_line(Vector2(0.0, -extent.y), Vector2.ZERO, AXIS, 1.0, 4.0)
