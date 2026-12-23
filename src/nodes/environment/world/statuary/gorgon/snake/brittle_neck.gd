class_name BrittleNeck
extends Node
## The stone neck of the snake it is under bears him once. It cracks under him, a moment later it breaks off and falls.

const CRACKED := &"cracked"
const GONE := &"gone"
## px from the head on that break off, up to the bend behind the step
const LONG := 150.0
const PULL := 900.0
const FALLS := 420.0

@export_range(0.1, 3.0, 0.05) var cracks_after := 0.5
@export_range(0.1, 3.0, 0.05) var breaks_after := 1.0

var _worn := 0.0
var _speed := 0.0
var _fallen := 0.0

@onready var _snake: GorgonSnake = get_parent()
@onready var _line: Line2D = _snake.get_node(^"Line")
@onready var _skull: Node2D = _snake.get_node(^"Head")
@onready var _crumbs: CPUParticles2D = _snake.get_node(^"Step/Crumbs")
@onready var _sound: SoundCue = _snake.get_node(^"Mark/Sound")


func _ready() -> void:
	set_process(false)


## in her tick, once no snake lives
func step(delta: float) -> void:
	if _worn == 0.0 and not _snake.carries_him():
		return
	var before := _worn
	_worn += delta
	if before < cracks_after and _worn >= cracks_after:
		_crack()
	elif before < cracks_after + breaks_after and _worn >= cracks_after + breaks_after:
		_break_off()


func is_cracked() -> bool:
	return _worn >= cracks_after


func mend() -> void:
	set_process(false)
	_worn = 0.0
	_skull.visible = true
	_line.set_instance_shader_parameter(CRACKED, 0.0)
	_line.set_instance_shader_parameter(GONE, 0.0)
	if _snake.is_stone:
		_snake.set_solid(true)


func _process(delta: float) -> void:
	_speed += PULL * delta
	_fallen += _speed * delta
	_skull.position.y += _speed * delta
	_skull.rotation -= 1.6 * delta
	if _fallen > FALLS:
		_skull.visible = false
		set_process(false)


func _crack() -> void:
	_line.set_instance_shader_parameter(CRACKED, 1.0)
	_crumbs.restart()
	_sound.say_at(_crumbs.global_position, &"crack", 0.7)


func _break_off() -> void:
	_line.set_instance_shader_parameter(GONE, LONG)
	_snake.set_solid(false)
	_crumbs.restart()
	_sound.say_at(_crumbs.global_position, &"crusher_hit", 0.8)
	_speed = 0.0
	_fallen = 0.0
	set_process(true)
