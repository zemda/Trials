class_name HallHours
extends Node
## How late it is behind the cloth, counted in pictures and beats of the beam. A death undoes his work, never the hour.

## the beam has beaten
signal struck
## every lamp is down, now things come and go unseen
signal darkest
signal wove(strips: int)

## seconds from a beat to the darkest moment
@export var falls_in := 0.067

var _picture := 0
var _beats := 0
var _woven := 0


func _ready() -> void:
	for node in get_tree().get_nodes_in_group(LevelManager.RESETS):
		if node is LoomRoller:
			var roller := node as LoomRoller
			_picture = roller.wound
			roller.begun.connect(_on_begun)
		elif node is LoomBatten:
			(node as LoomBatten).beaten.connect(_on_beaten)


## x is a picture, y how often the beam has beaten it
func is_past(hour: Vector2i) -> bool:
	return _picture > hour.x or _picture == hour.x and _beats >= hour.y


func _on_begun(picture: int) -> void:
	_weave(0)
	if picture > _picture:
		_picture = picture
		_beats = 0
		darkest.emit()


func _on_beaten() -> void:
	_weave(_woven + 1)
	_beats = maxi(_beats, _woven)
	struck.emit()
	get_tree().create_timer(falls_in, false).timeout.connect(_on_darkest)


func _on_darkest() -> void:
	darkest.emit()


func _weave(strips: int) -> void:
	_woven = strips
	wove.emit(strips)
