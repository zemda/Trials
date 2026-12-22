class_name CreatureSheet
extends Resource
## the parts of a body, cut from one small picture. they are drawn in the order they stand here

## not colours but data, see creature_skin.gdshader
@export var picture: Texture2D
@export var names := PackedStringArray()
@export var cuts: Array[Rect2] = []
@export var pivots := PackedVector2Array()
## 0 to 31, neighbours of the same order grow together, between two orders there is an edge
@export var orders := PackedByteArray()
## 1 for what is on the far side of the body
@export var far := PackedByteArray()
@export_group("Light")
## the part its own light comes from, how far that reaches (px) and how bright it is
@export var glow_from := ""
@export var glow_reach := 44.0
@export_range(0.0, 1.0) var glow := 0.0
## none is the light of creatures in the map
@export var glow_tint := Color.TRANSPARENT
## the part round which the wall behind it is darker, half of how far (px) and how much
@export var dark_from := ""
@export var dark_size := Vector2(48.0, 32.0)
@export_range(0.0, 1.0) var dark := 0.0
