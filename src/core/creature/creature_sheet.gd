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
