class_name Hanger
extends Dangle
## A chain, a root or a vine in pieces.

@export var segment: Texture2D
@export var tip: Texture2D
## the map kit art that replaces the segment, empty keeps the own one
@export var kit_key: StringName
## tint of every piece, darkens kit art for the distance
@export var shade := Color.WHITE
@export var min_segments := 2
@export var max_segments := 5

var _pieces: Array[Sprite2D] = []


func _ready() -> void:
	var origin: Vector2 = (get_parent() as Node2D).position + position if get_parent() is ForegroundFade else position
	var pick := hash(Vector2i(origin.round()))
	if kit_key != &"":
		segment = MapKit.texture_for(self, kit_key, segment)
	var count := min_segments + pick % (max_segments - min_segments + 1)
	for i in count:
		var piece := Sprite2D.new()
		piece.texture = tip if tip != null and i == count - 1 else segment
		piece.centered = false
		piece.modulate = shade
		piece.offset = Vector2(-piece.texture.get_width() * 0.5, 0.0)
		add_child(piece)
		_pieces.append(piece)
		add_link(piece.texture.get_height())
	settle()
	_lay_out()


func _process(delta: float) -> void:
	super(delta)
	_lay_out()


func _lay_out() -> void:
	for i in _pieces.size():
		_pieces[i].position = points[i]
		_pieces[i].rotation = points[i].angle_to_point(points[i + 1]) - PI * 0.5
