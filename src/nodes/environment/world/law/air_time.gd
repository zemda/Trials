class_name AirTime
extends Node
## how long the world has gone on since the player last came from a flag, the whole picture is drawn for this time

const GROUP := &"air_time"

## between two ticks it is where the player is drawn
var seconds := 0.0

var _ticks := 0
var _step := 0
var _starts_over := false
var _law: WorldLaw


static func of(node: Node) -> AirTime:
	return node.get_tree().get_first_node_in_group(GROUP) as AirTime


func _enter_tree() -> void:
	add_to_group(GROUP)
	# whoever shows it reads it later in the same frame
	process_priority = -10
	_law = WorldLaw.of(self)
	# before anybody else hears of it
	_law.passed.connect(_on_passed)


func _ready() -> void:
	add_to_group(LevelManager.RESETS)


## the picture stays as it is until he is back
func reset() -> void:
	_starts_over = true


func _process(_delta: float) -> void:
	if _starts_over and not GameManager.get_player().is_dead:
		_starts_over = false
		_ticks = 0
	var ahead := 0.0 if _law.flow == 0 else _step * (1.0 - Engine.get_physics_interpolation_fraction())
	seconds = (_ticks - ahead) / Engine.physics_ticks_per_second


## at the last tick, for what does not wait for a frame
func now() -> float:
	return float(_ticks) / Engine.physics_ticks_per_second


func _on_passed(ticks: int) -> void:
	_step = ticks
	_ticks += ticks
