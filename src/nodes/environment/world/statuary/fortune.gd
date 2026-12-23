class_name Fortune
extends Gamble
## blind, her palm on the paving: the lamp at one ear and then the other, his look means nothing to her

var _stood := 0.0

@onready var _ear_ahead: CanvasItem = $EarAhead/Lit
@onready var _ear_behind: CanvasItem = $EarBehind/Lit


func _point(lean: float) -> void:
	_ear_ahead.visible = lean >= 0.0
	_ear_behind.visible = lean < 0.0


## in her hand where he stepped on it
func _seat() -> Vector2:
	return Vector2(_stood, global_position.y)


func _play() -> void:
	_stood = _player.global_position.x
	super()


func _set_down(way: GambleWay) -> void:
	super(way)
	if way == _behind and not _player.is_dead:
		_begin_again()


## the flag where he lands is his again and those up to her have not seen him yet, else dying were the shorter way
func _begin_again() -> void:
	var flags := get_tree().get_nodes_in_group("checkpoints")
	var here: Checkpoint = null
	for flag: Checkpoint in flags:
		if here == null or _off(flag) < _off(here):
			here = flag
	here.take()
	for flag: Checkpoint in flags:
		if flag != here and flag.global_position.x > here.global_position.x and flag.global_position.x < global_position.x:
			flag.forget()


func _off(flag: Checkpoint) -> float:
	return absf(flag.global_position.x - _player.global_position.x)
