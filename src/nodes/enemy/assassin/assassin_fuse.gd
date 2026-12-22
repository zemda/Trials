class_name AssassinFuse
extends RefCounted
## the last moments before it bursts: all of it flashes red, faster and faster, and swells with every flash

## shares of the fuse at which it goes red and pale by turns, after the last one it stays red
const TURNS: PackedFloat32Array = [0.0, 0.18, 0.31, 0.45, 0.55, 0.65, 0.71, 0.78, 0.85]
const SWELL := 0.06

## how often it went red
var flashes := 0

var _figure: CreatureFigure
var _red := false


func _init(figure: CreatureFigure) -> void:
	_figure = figure


## true in the tick of a flash
func burn(share: float, seat: Vector2) -> bool:
	var turns := TURNS.bsearch(share, false)
	var red := turns % 2 == 1
	var flash := red and not _red
	if red != _red:
		_red = red
		_figure.burn(red)
	flashes = (turns + 1) >> 1
	_figure.swell(1.0 + SWELL * flashes, seat)
	return flash


func out() -> void:
	flashes = 0
	_red = false
	_figure.burn(false)
	_figure.swell(1.0, Vector2.ZERO)
