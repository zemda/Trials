class_name EchoShrine
extends Node2D

enum Phase { ARMED, AWAKE, ENDING, ENDED }

const TRIGGER := Rect2(-8.0, -96.0, 16.0, 96.0)
const PIP_SPACING := 3.0
const PULSE_RATE := 1.0 / 0.3
const FIRST_LOOK := DoubleLook.SHADER

## Seconds the first echo stays behind the player
@export_range(0.25, 10.0, 0.05) var delay: float = 1.5
## Echoes that wake here, each one spacing seconds further behind
@export_range(1, 6) var count: int = 1
@export_range(0.1, 5.0, 0.05) var spacing: float = 0.75
## Seconds of the tear-out after waking in which an echo cannot kill
@export_range(0.0, 2.0, 0.05) var grace: float = 0.5
## Seconds after a respawn inside the section before the echoes form again at the checkpoint
@export_range(0.0, 5.0, 0.05) var respawn_grace: float = 0.75
## The first checkpoint taken after waking ends the echoes like a ward
@export var end_at_checkpoint: bool = false
## Wards with the same tag end these echoes
@export var tag: String = ""

var phase := Phase.ARMED
var start_tick := -1
var end_tick := -1
@export_storage var _inside := PackedStringArray()
@export_storage var _after := PackedStringArray()
var _pulse := 0.0

@onready var _eye: Sprite2D = $Eye
@onready var _pips: Node2D = $Pips


func _ready() -> void:
	add_to_group(&"echo_shrines")
	EchoDirector.of(self).add_shrine(self)
	var first := _pips.get_child(0) as Sprite2D
	for _i in range(1, count):
		var pip := Sprite2D.new()
		pip.texture = first.texture
		_pips.add_child(pip)
	for i in _pips.get_child_count():
		(_pips.get_child(i) as Sprite2D).position.x = (i - (count - 1) / 2.0) * PIP_SPACING
	_show_phase()


func _process(delta: float) -> void:
	_pulse += delta * PULSE_RATE
	_eye.modulate.a = 0.6 + 0.4 * sin(_pulse)


func is_armed() -> bool:
	return phase == Phase.ARMED


func delay_ticks(index: int) -> int:
	return roundi((delay + spacing * index) * Engine.physics_ticks_per_second)


func longest_delay_ticks() -> int:
	return delay_ticks(count - 1)


func trigger_rect() -> Rect2:
	return Rect2(global_position + TRIGGER.position, TRIGGER.size)


func wake(tick: int) -> void:
	phase = Phase.AWAKE
	start_tick = tick
	end_tick = -1
	_show_phase()


func end(tick: int) -> void:
	if phase != Phase.AWAKE:
		return
	phase = Phase.ENDING
	end_tick = tick
	_show_phase()


func finish() -> void:
	phase = Phase.ENDED
	_show_phase()


func rearm() -> void:
	phase = Phase.ARMED
	start_tick = -1
	end_tick = -1
	_show_phase()


func note_checkpoint(checkpoint: Node) -> void:
	var path := String(get_path_to(checkpoint))
	match phase:
		Phase.AWAKE:
			if end_at_checkpoint:
				_after.append(path)
			else:
				_inside.append(path)
		Phase.ENDING, Phase.ENDED:
			_after.append(path)


func is_inside(checkpoint: Node) -> bool:
	return checkpoint != null and _inside.has(String(get_path_to(checkpoint)))


func is_after(checkpoint: Node) -> bool:
	return checkpoint != null and _after.has(String(get_path_to(checkpoint)))


func _show_phase() -> void:
	if not is_node_ready():
		return
	_eye.modulate = Color.WHITE if phase != Phase.ENDED else Color(0.35, 0.35, 0.4)
	_eye.visible = phase != Phase.ENDED
	_pips.visible = phase == Phase.ARMED
	set_process(phase == Phase.ARMED)
