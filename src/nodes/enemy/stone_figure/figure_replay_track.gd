extends ReplayTrack
## a recording holds where it went and which way it looked, a copy stands once it has left its knees


class FigureCopy:
	extends GhostVisualCopy.Result
	var art: Sprite2D
	var home := Vector2.ZERO
	var plinth := 0.0
	var stands := false

	func place(pos: Vector2, rot: float, flip: bool) -> void:
		super(pos, rot, flip)
		# as the live one turns, round its feet
		art.scale.x = -1.0 if flip else 1.0
		var kneels := not stands and pos.distance_squared_to(home) < 1.0
		art.frame = StoneFigure.Pose.KNEELS if kneels else StoneFigure.Pose.STANDS
		art.position.y = -plinth if kneels else 0.0


func read_flip() -> bool:
	return (target() as StoneFigure).faces_left()


func build_copy(copy_name: String) -> GhostVisualCopy.Result:
	var figure := target() as StoneFigure
	var real := figure.get_node("Art") as Sprite2D
	var copy := FigureCopy.new()
	copy.root = GhostVisualCopy.new_root(copy_name)
	copy.base_scale_x = 0.0
	copy.home = figure.global_position
	copy.plinth = figure.plinth
	copy.stands = figure.stands
	copy.art = Sprite2D.new()
	copy.art.texture = real.texture
	copy.art.hframes = real.hframes
	copy.art.centered = false
	copy.art.offset = real.offset
	copy.root.add_child(copy.art)
	return copy
