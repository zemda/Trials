class_name TurnsHim
extends Sprite2D
## The light on something he has run past. While he does not look back at it, it cracks, is lit from behind and the view gives way towards it.

@export var stone: FallsToDust
@export var view: ViewShift
@export var grit: CPUParticles2D
@export var sound: SoundCue
## s past it without a look back
@export_range(0.0, 10.0, 0.1) var waits := 2.0
## s from one crack to the next
@export_range(0.5, 20.0, 0.1) var again := 3.5
@export_range(0.1, 5.0, 0.1) var brightens_for := 1.6

var _waited := 0.0
var _player: Player


func _ready() -> void:
	_player = GameManager.get_player()
	modulate.a = 0.0


func _physics_process(delta: float) -> void:
	var is_past := not stone.is_dust and not _player.is_dead and _player.global_position.x > stone.global_position.x + stone.when_past
	if not is_past:
		_waited = 0.0
	elif PlayerGaze.of(self).side > 0:
		var cracks := _cracks()
		_waited += delta
		if _cracks() > cracks:
			grit.restart()
			sound.say(&"crack", 0.5)
	var calls := _cracks() > 0
	if view.monitoring != calls:
		view.monitoring = calls
	modulate.a = move_toward(modulate.a, float(calls), delta / brightens_for)


func _cracks() -> int:
	return 0 if _waited < waits else 1 + floori((_waited - waits) / again)
