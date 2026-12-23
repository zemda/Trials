class_name RamBell
extends Node2D
## The bell at the neck of the ram's head: it rings when who wears it storms off, and at the edge of the view when the light comes back and a puppet is to wear it.

## px a second, he does not run that fast
const STORMS := 330.0

@export var costume: Costume

var _was_at := NAN
var _storms := false
@onready var _sound := SoundCue.under(self, 900.0)


func _ready() -> void:
	if costume.stage != null:
		costume.stage.began.connect(_announce)


func _physics_process(delta: float) -> void:
	var wearer := _wearer()
	if wearer == null:
		_was_at = NAN
		_storms = false
		return
	var at := wearer.global_position.x
	var storms := not is_nan(_was_at) and absf(at - _was_at) > STORMS * delta
	if storms and not _storms:
		_sound.say_at(wearer.global_position, &"bell")
	_storms = storms
	_was_at = at


func _announce() -> void:
	for puppet in costume.stage.cast.puppets:
		if puppet.wears(costume):
			var view := DepthPlane.view_rect(get_viewport())
			_sound.say_at(puppet.begins_at().clamp(view.position, view.end), &"bell")


func _wearer() -> Node2D:
	if costume.is_on_him():
		return GameManager.get_player()
	if costume.stage != null:
		for puppet in costume.stage.cast.puppets:
			if puppet.part != null and not puppet.is_held and puppet.costume() == costume:
				return puppet
	return null
