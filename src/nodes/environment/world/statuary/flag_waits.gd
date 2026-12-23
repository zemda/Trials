class_name FlagWaits
extends Node
## Child of a flag: it is not there until all of the channels are on.

const FADES := 0.5

## comma separated
@export var channels := ""

var _all: SwitchInput

@onready var _flag: Checkpoint = get_parent()


func _ready() -> void:
	_all = SwitchInput.new(_flag)
	_all.channel = channels
	_all.all = true
	_flag.modulate.a = 0.0
	_flag.monitoring = false


func _physics_process(delta: float) -> void:
	var up := _flag.is_taken() or _all.wanted()
	if _flag.monitoring != up:
		_flag.monitoring = up
	_flag.modulate.a = move_toward(_flag.modulate.a, float(up), delta / FADES)
