class_name Shuttle
extends Trap
## a shuttle shot from its box along the floor at knee height, it kills and cuts threads

## its box lights, what sits on the warp has time to duck
signal warned(from_far: bool)
signal shot(from_far: bool)
signal landed(from_far: bool)

const TILE := 16.0
## tiles it lies back in its box, and its nose looks out while the box is lit
const RESTS := -1.9
const NOSE := -0.5

## tiles to the other box, negative to the left
@export var reach := 30.0
## tiles a second
@export var speed := 37.0
## seconds its box is lit before it comes
@export var warn := 0.5
## without one it only comes when sent
@export var clock: WarpClock
## every so many clacks
@export_range(1, 16) var every := 2
## which of them
@export_range(0, 15) var on_clack := 0
## seconds after the clack
@export var after := 0.0
## from one box and the other in turn, else always from this one
@export var in_turn := true

var from_far := false
## ticks until it leaves the box
var wait := 0
var travelled := 0.0
## px it has come out of its box before it flies
var peek := RESTS * TILE

@onready var _blade: Node2D = $Blade
@onready var cue: SoundCue = $Blade/Cue
@onready var flies: SoundLoop = $Blade/Flies


func _setup() -> void:
	if clock != null:
		clock.swapped.connect(_on_clack)


## with shows it knocks and peeks out of its box that long before the box lights
func send(from_other := false, shows := 0.0) -> void:
	_arm(from_other, roundi((warn + shows) * Engine.physics_ticks_per_second))


func is_flying() -> bool:
	return fsm.current_state == fsm.state_list[fsm.states.FLYING]


func is_coming() -> bool:
	return fsm.current_state != fsm.state_list[fsm.states.IDLE]


func is_lit() -> bool:
	return is_coming() and wait <= roundi(warn * Engine.physics_ticks_per_second)


## middle of the shuttle at so much of its way, from the node
func middle(gone: float) -> Vector2:
	var start := reach * TILE if from_far else 0.0
	var way := -signf(reach) if from_far else signf(reach)
	return Vector2(start + way * gone, -TILE)


func _on_clack(_group: int) -> void:
	var next := clock.beats + 1
	if next % every != on_clack % every:
		return
	var turn := floori((next - on_clack % every) / float(every)) % 2
	_arm(in_turn and turn == 1, roundi((clock.beat + after) * Engine.physics_ticks_per_second))


func _arm(from_other: bool, ticks: int) -> void:
	if is_coming():
		return
	from_far = from_other
	wait = maxi(ticks, 1)
	set_physics_process(true)
	fsm.change_state_to(fsm.states.WAITING)


func _is_lethal() -> bool:
	return is_flying()


func is_deadly_to_enemies() -> bool:
	return true


func _apply_pose() -> void:
	_blade.position = middle(travelled + peek)


func _reset_state() -> void:
	wait = 0
	travelled = 0.0
	super()
	from_far = false
	lie_back()


## in the box it is shot from next
func lie_back() -> void:
	peek = RESTS * TILE
	_apply_pose()
	_blade.reset_physics_interpolation()


func length() -> float:
	return ($Blade/HazardArea/CollisionShape2D.shape as RectangleShape2D).size.x
