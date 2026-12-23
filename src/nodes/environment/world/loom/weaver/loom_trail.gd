class_name LoomTrail
extends Node2D
## The cloth keeps where he walked, a stitch for every row, and a band for every loose end he brought it.

## px of cloth for one stitch
const ROW := 4.0
const NONE := -1000.0
## px of cloth that can be seen under him
const SEEN := 340.0

@export var stitch: Texture2D
## the bands under each other in one picture
@export var bands: Texture2D
@export var band_height := 12.0
## px/s a band runs to the sides
@export var spreads := 420.0
## half of the cloth
@export var half := 112.0

var _steps := PackedFloat32Array()
var _bands: Array[Vector2] = []
var _ages := PackedFloat32Array()
var _edge := 0.0


func clear(length: float) -> void:
	_steps.resize(ceili(length / ROW) + 1)
	_steps.fill(NONE)
	_bands.clear()
	_ages.clear()
	_edge = 0.0
	queue_redraw()


## the cloth is woven up to here, with him at x or in the air
func grow(edge: float, x: float, stands: bool, delta: float) -> void:
	for i in range(floori(_edge / ROW), floori(edge / ROW)):
		_steps[i] = clampf(x, -half + 4.0, half - 4.0) if stands else NONE
	_edge = edge
	for i in _ages.size():
		_ages[i] += delta
	queue_redraw()


func tie(x: float) -> void:
	_bands.append(Vector2(x, -_edge))
	_ages.append(0.0)


func _draw() -> void:
	for i in range(maxi(0, floori((_edge - SEEN) / ROW)), floori(_edge / ROW)):
		if _steps[i] != NONE:
			draw_texture(stitch, Vector2(roundf(_steps[i]) - 3.0, -(i + 1) * ROW))
	for i in _bands.size():
		var from := _bands[i]
		# rolled up, or far under him
		if from.y < -_edge or from.y + _edge > SEEN:
			continue
		var wide := _ages[i] * spreads
		var left := maxf(-half, from.x - wide)
		var right := minf(half, from.x + wide)
		var x := left
		while x < right:
			var cell := floorf((x + half) / 16.0) * 16.0 - half
			var end := minf(cell + 16.0, right)
			var part := Rect2(x - cell, i * band_height, end - x, band_height)
			draw_texture_rect_region(bands, Rect2(x, from.y, end - x, band_height), part)
			x = end
