class_name WaterProp
extends WaterPlane

@export var art: Texture2D
## drawn over it, shines through the fog
@export var lights: Texture2D
## px of the picture under water
@export var sunk := 14.0
## px after which each comes again when the land goes by, 0 never
@export var period := 0.0
## off for what stands on land
@export var mirrored := true
## seen through when he is in the row behind it
@export var clears_view := false

var _turns := PackedFloat32Array()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_turns.resize(get_child_count())
	super()


func _in_the_fog() -> float:
	return super() if clears_view else maxf(super(), 0.0)


func _follow_view() -> void:
	super()
	if period > 0.0 and _comes_round():
		queue_redraw()


func _comes_round() -> bool:
	var changed := false
	for i in _turns.size():
		var turn := _turn((get_child(i) as Node2D).position.x, period)
		changed = changed or turn != _turns[i]
		_turns[i] = turn
	return changed


func _draw() -> void:
	var size := art.get_size()
	var part := Rect2(0.0, 0.0, size.x, size.y - sunk)
	for i in get_child_count():
		var spot: Marker2D = get_child(i)
		for up in HousePainter.TURNS:
			if up < 0.0 and not mirrored:
				continue
			draw_set_transform(Vector2(spot.position.x + _turns[i], water), 0.0, spot.scale * Vector2(1.0, up))
			var place := Rect2(Vector2(-size.x * 0.5, -part.size.y), part.size)
			draw_texture_rect_region(art, place, part, HousePainter.BODY if up > 0.0 else HousePainter.MIRRORED)
			if lights != null:
				draw_texture_rect_region(lights, place, part, HousePainter.LIGHTS)
