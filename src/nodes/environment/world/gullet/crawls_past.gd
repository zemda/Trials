class_name CrawlsPast
extends Sprite2D
## the side of something long on its way past, the picture repeats

## px/s, less than 0 goes up
@export var pace := -58.0
## how much of its pace it loses between two pushes
@export_range(0.0, 1.0, 0.05) var falters := 0.7
@export_range(0.5, 6.0, 0.1, "suffix:s") var push := 2.2

var _gone := 0.0
var _clock := 0.0


func _process(delta: float) -> void:
	_clock = fmod(_clock + delta, push)
	var strength := 1.0 - falters * (0.5 + 0.5 * cos(_clock / push * TAU))
	_gone = fposmod(_gone - pace * strength * delta, texture.get_height())
	region_rect.position.y = floorf(_gone)
