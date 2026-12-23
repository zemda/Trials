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
const BREACH := preload(ART + "breach.svg")
const BREACH_LIGHTS := preload(ART + "breach_lights.svg")
const DUST := preload(ART + "sand.svg")
const GLOW := preload("res://nodes/environment/world/bellwether/chapel/candle_glow.tres")
const TOWER := preload(ART + "tower.svg")
const TOWER_LIGHTS := preload(ART + "tower_lights.svg")
const BAY := 108.0
const BAYS := 4
const EAVES := -356.0
const ROOF_TOP := -536.0
const DORMERS: Array[Vector2] = [Vector2(81.0, -466.0), Vector2(295.0, -466.0)]
const TOWER_AT := Vector2(428.0, -552.0)
# where he gets in, her top left corner is torn off
const BREACH_AT := Vector2(-26.0, -524.0)
const SHINES := Rect2(-130.0, -560.0, 230.0, 200.0)
# out of it at each step, that long
const DUST_AT := Vector2(-31.0, -424.0)
const DUST_FALLS: Array[float] = [170.0, 300.0, 430.0]
const DUST_GRAVITY := 260.0
const DUST_RUNS := 90.0
const POURS := 0.9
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
	_lit(BREACH, BREACH_LIGHTS, BREACH_AT, 0.0)
	_canvas.draw_texture_rect(GLOW, Rect2(SHINES.position - BREACH_AT, SHINES.size), false, LIGHTS)
	_dust()


# always a little, more with her step
func _dust() -> void:
	_canvas.draw_set_transform_matrix(Transform2D(pose.lean, _seen(_over(DUST_AT, 0.0))))
	var now := Time.get_ticks_msec() * 0.001
	for low in DUST_FALLS:
		var size := Vector2(DUST.get_width(), low)
		Pour.draw(_canvas, DUST, Vector2(3.0, 0.0), size, DUST_GRAVITY, now, -1.0, DUST_RUNS, Color(BODY, 0.3))
		Pour.draw(_canvas, DUST, Vector2.ZERO, size, DUST_GRAVITY, pose.breath, pose.breath - POURS, DUST_RUNS, Color(BODY, 0.5))


# as much of the other side as he sees over her far legs
func rear() -> void:
	_wall(DEEP)
	_panel(SILL, SILL_AT, DEEP)


func _wall(z: float) -> void:
	for i in BAYS:
		var corner := Vector2(BAY * i, EAVES)
		_panel(WALL, corner, z)
		_panel(WALL_LIGHTS, corner, z, LIGHTS)


func _lit(art: Texture2D, lights: Texture2D, corner: Vector2, z: float) -> void:
	_panel(art, corner, z)
	_panel(lights, corner, z, LIGHTS)
