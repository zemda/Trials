class_name ChapelFront
extends ChapelBrush
# her side as they see it from the land, between him and her nave

const WALL := preload(ART + "wall.svg")
const WALL_LIGHTS := preload(ART + "wall_lights.svg")
const ROOF := preload(ART + "roof.svg")
const ROOF_LIGHTS := preload(ART + "roof_lights.svg")
const DORMER := preload(ART + "dormer.svg")
const DORMER_LIGHTS := preload(ART + "dormer_lights.svg")
const BUTTRESS := preload(ART + "buttress.svg")
const TOWER := preload(ART + "tower.svg")
const TOWER_LIGHTS := preload(ART + "tower_lights.svg")
const BAY := 108.0
const BAYS := 4
# behind its right window nobody has lit a candle
const DARK_BAY := 1
const LEFT_WINDOW := Rect2(0.0, 0.0, 54.0, 180.0)
const EAVES := -356.0
const ROOF_TOP := -536.0
const DORMERS: Array[Vector2] = [Vector2(81.0, -466.0), Vector2(295.0, -466.0)]
const TOWER_AT := Vector2(428.0, -552.0)
# as they come towards us
const DORMER_Z := -5.0
const TOWER_Z := -9.0
const BUTTRESS_Z := -13.0
const BUTTRESS_TOP := -412.0
const PINNACLE := 54.0
# they lost theirs
const BROKEN: Array[int] = [3, 6]


func facade() -> void:
	_wall(0.0)
	_lit(ROOF, ROOF_LIGHTS, Vector2(0.0, ROOF_TOP), 0.0)
	for corner in DORMERS:
		_lit(DORMER, DORMER_LIGHTS, corner, DORMER_Z)
	var size := BUTTRESS.get_size()
	for i in BAYS * 2:
		var cut := PINNACLE if i in BROKEN else 0.0
		_panel(BUTTRESS, Vector2(BAY * 0.5 * i - size.x * 0.5, BUTTRESS_TOP + cut), BUTTRESS_Z, BODY, Rect2(0.0, cut, size.x, size.y - cut))
	_lit(TOWER, TOWER_LIGHTS, TOWER_AT, TOWER_Z)


# as much of the other side as he sees over her far legs
func rear() -> void:
	_wall(DEEP)
	_panel(SILL, SILL_AT, DEEP)


func _wall(z: float) -> void:
	for i in BAYS:
		var corner := Vector2(BAY * i, EAVES)
		_panel(WALL, corner, z)
		_panel(WALL_LIGHTS, corner, z, LIGHTS, LEFT_WINDOW if i == DARK_BAY else Rect2())


func _lit(art: Texture2D, lights: Texture2D, corner: Vector2, z: float) -> void:
	_panel(art, corner, z)
	_panel(lights, corner, z, LIGHTS)
