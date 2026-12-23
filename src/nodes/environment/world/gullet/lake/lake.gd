class_name Lake
extends Node2D

signal tugged(way: float)

const GROUP := &"lakes"
const TILE := 16.0

## in tiles, shore to shore and bed to surface
@export var size := Vector2(40.0, 3.5)
## tiles per second
@export var flow := 10.0
## tiles per second each second while a beat drives it
@export var drive := 14.0
## and once it has let go
@export var drag := 5.0
## seconds a beat drives it
@export var run_time := 3.1
## where the first beat drives it
@export_enum("right:1", "left:-1") var first := 1
## tiles from the bed to the ceiling of a hall that turns over, none: it never turns
@export var height := 0.0

var current := 0.0
var next := 1
var under := 1.0
var drift := 0.0

var floats: Array[LakeFloat] = []

var _driven := 0.0
var _turned := false
var _home: Vector2
var _halls: TurningHalls
var _lift := 0.0
var _drop := 0.0
var _bed := 0.0

@onready var _fsm: FSM = $FSM
@onready var _look: CanvasItem = $Look
@onready var _sight: VisibleOnScreenNotifier2D = $Sight


static func around(node: Node2D) -> Lake:
	for lake: Lake in node.get_tree().get_nodes_in_group(GROUP):
		if lake.holds(node.global_position):
			return lake
	return null


func _enter_tree() -> void:
	add_to_group(GROUP)
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	# moves its floats before the player moves
	process_physics_priority = -1
	_home = position
	next = first
	var extent := size * TILE
	var shape := RectangleShape2D.new()
	shape.size = extent - Vector2(0.0, 4.0)
	($Acid/Shape as CollisionShape2D).shape = shape
	($Acid as Node2D).position.y = -extent.y / 2.0 + 2.0
	_sight.rect = Rect2(-extent.x / 2.0, -extent.y - 3.0 * TILE, extent.x, extent.y + 3.0 * TILE)
	_sight.screen_entered.connect(_look.queue_redraw)
	Heartbeat.of(self).beat.connect(_on_beat)
	_halls = TurningHalls.of(self)
	if _halls != null:
		_halls.turned.connect(func() -> void: _turned = true)
		var loose := Loose.new()
		loose.crossed.connect(_on_crossed)
		add_child(loose)
	_fsm.host = self
	set_physics_process(false)


func holds(point: Vector2) -> bool:
	var local := point - global_position
	return absf(local.x) <= size.x * TILE / 2.0 and local.y <= 0.0 and local.y >= -(size.y + 2.0) * TILE


func lies_still() -> bool:
	return under == 1.0 and current == 0.0


func join(raft: LakeFloat) -> void:
	floats.append(raft)
	_place_floats()


func reset() -> void:
	current = 0.0
	next = first
	under = 1.0
	drift = 0.0
	_driven = 0.0
	_turned = false
	_lift = 0.0
	_drop = 0.0
	position = _home
	reset_physics_interpolation()
	for raft in floats:
		raft.go_home()
	_fsm.change_state_to_default()
	_place_floats()
	set_physics_process(false)
	_redraw()


func _physics_process(delta: float) -> void:
	_fsm.step(delta)
	_place_floats()
	_redraw()


func run(delta: float) -> bool:
	_driven = maxf(_driven - delta, 0.0)
	var goal := signf(-next) * flow if _driven > 0.0 else 0.0
	var change := (drive if _driven > 0.0 else drag) * delta
	var before := current
	current = move_toward(current, goal, change)
	drift += (before + current) / 2.0 * TILE * delta
	var moving := _driven > 0.0 or current != 0.0
	for raft in floats:
		moving = raft.run(self, goal, change, delta) or moving
	return moving


func hang(share: float) -> void:
	_lift = _drop * (1.0 - share)
	position.y = _bed - _lift
	force_update_transform()


func _place_floats() -> void:
	for raft in floats:
		raft.lie_on(self)


func _on_beat() -> void:
	if _fsm.current_state == _fsm.default_state:
		_driven = run_time
		set_physics_process(true)
	next = -next
	_redraw()


# the occupied rows are the same, so the origin moves to their other side
func _on_crossed(_map: Transform2D) -> void:
	var extent := size.y * TILE
	position.y += extent
	_lift = height * TILE - extent - _lift
	_drop = _lift
	_bed = position.y + _lift
	current = 0.0
	_driven = 0.0
	for raft in floats:
		raft.speed = 0.0
	if _turned and _halls.mirror.shares_frame(global_position - Vector2(0.0, extent / 2.0)):
		under = -1.0
		_fsm.change_state($FSM/State_Clings as FSMState)
	else:
		under = 1.0
		hang(1.0)
		_fsm.change_state_to_default()
	_turned = false
	_place_floats()
	set_physics_process(true)
	reset_physics_interpolation()
	_redraw()


func _redraw() -> void:
	if _sight.is_on_screen():
		_look.queue_redraw()
