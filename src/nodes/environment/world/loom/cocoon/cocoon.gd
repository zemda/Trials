class_name Cocoon
extends Node2D
## Something hangs in it and breathes, and holds its breath while he passes.

## seconds, 0 does not breathe
@export var breath := 4.2
## px from its beam to the knot
@export var string := 14.0
@export_range(0.0, 0.3) var swell := 0.07
## px to his side within which it holds
@export var holds_within := 72.0
## px of this side it hangs lower than
@export var holds_below := 160.0

var _phase := 0.0
var _size := RigSpring.new(1.4, 0.8)

@onready var _shell: Node2D = $Shell
@onready var _cue: SoundCue = $Cue
@onready var _string: Line2D = $String


func _ready() -> void:
	# not all of them in step
	_phase = fposmod(global_position.x / 97.0, 1.0)
	_string.set_point_position(0, _string.get_point_position(1) - Vector2(0.0, string))


func _physics_process(delta: float) -> void:
	if breath <= 0.0:
		return
	var player := GameManager.get_player()
	var away := player.global_position - global_position
	var held := absf(away.x) < holds_within and away.y > -holds_within and away.y < holds_below
	if not held:
		_phase += delta / breath
		if _phase >= 1.0:
			_phase -= 1.0
			_cue.say(&"breath")
	var full := _size.step(1.0 if held else sin(_phase * TAU), delta)
	_shell.scale = Vector2(1.0 + swell * full, 1.0 + swell * 0.4 * full)
