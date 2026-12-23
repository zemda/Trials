class_name BrittleColumn
extends LookShade
## A column that hides him from a mask only once. Behind it he hears it crack, and as the lids close it falls away from him.

const TILTS := 0.035
const TREMBLES := 0.006

@export var mask: Mask
## s in its shade under open eyes until it breaks
@export_range(0.1, 5.0, 0.1) var cracks_after := 0.8
@export_range(0.1, 3.0, 0.1) var falls_for := 0.8
@export var shake := 3.0

var _worn := 0.0
var _over := 0.0
var _is_falling := false
var _player: Player

## turns round the edge it falls over, that far over the ground
@onready var _stone: Node2D = $Stone
@onready var _stands_at := _stone.position
@onready var _grit: CPUParticles2D = $Grit
@onready var _sound: SoundCue = $Sound


func _enter_tree() -> void:
	super()
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	_player = GameManager.get_player()
	mask.closed.connect(_on_closed)
	reset()


func _physics_process(delta: float) -> void:
	if _is_falling:
		_fall(delta)
	elif mask.look.is_open and _hides_him():
		var before := _worn
		_worn += delta
		if before == 0.0:
			_grit.restart()
			_sound.say(&"crack", 0.4)
		elif before < cracks_after and _worn >= cracks_after:
			_grit.restart()
			_sound.say(&"crack")
		_stone.rotation = TILTS * float(_worn >= cracks_after) + TREMBLES * sin(_worn * 70.0)


func reset() -> void:
	_worn = 0.0
	_over = 0.0
	_is_falling = false
	_stone.rotation = 0.0
	_stone.position = _stands_at
	if not LookShade.all.has(self):
		LookShade.all.append(self)
	set_physics_process(true)


func _hides_him() -> bool:
	var off := _player.global_position - global_position
	return not _player.is_dead and off.x < 0.0 and off.x > -length and off.y > -size.y


func _on_closed() -> void:
	if _worn < cracks_after or _is_falling:
		return
	_is_falling = true
	LookShade.all.erase(self)
	_grit.restart()


func _fall(delta: float) -> void:
	_over = minf(_over + delta / falls_for, 1.0)
	_stone.rotation = lerpf(TILTS, PI * 0.5, _over * _over)
	_stone.position.y = _stands_at.y * (1.0 - _over * _over)
	if _over == 1.0:
		set_physics_process(false)
		_player.camera.shake(shake, 0.35)
		_sound.say(&"falls")
