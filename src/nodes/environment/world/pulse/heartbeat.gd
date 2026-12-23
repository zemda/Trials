class_name Heartbeat
extends Node2D

signal beat
signal hurt(at: Vector2)
## he pressed and it beat
signal answered
## it comes back from far below
signal came_back

const GROUP := &"heartbeat"
## whoever in it says is_here() takes the key for itself, no heart beats on it there
const HUSHES := &"hushes_heart"
const ACTION := &"heartbeat"
const TENSE := 0.1
const SLACK := 0.8
const TREMBLE := 0.2
const BUFFER := 0.15
const WAY_BACK := 0.5

## s between two beats
@export var pause := 1.0

var age := INF

var _asked := INF
var _waited := INF
var _comes_back := false

@onready var _player: Player = GameManager.get_player()


## a heart above the node in the tree goes before the room it stands in, and that before the level's
static func of(node: Node) -> Heartbeat:
	var above := node.get_parent()
	while above != null:
		if above is Heartbeat:
			return above
		above = above.get_parent()
	var placed := node as Node2D
	var room: Heartbeat = null if placed == null else BeatRoom.around(placed)
	return room if room != null else node.get_tree().get_first_node_in_group(GROUP) as Heartbeat


func _enter_tree() -> void:
	add_to_group(GROUP)
	add_to_group(LevelManager.RESETS)


func _ready() -> void:
	# before everything that listens
	process_physics_priority = -1


func _physics_process(delta: float) -> void:
	age += delta
	_waited += delta
	_asked += delta
	if _comes_back and _waited >= WAY_BACK:
		_comes_back = false
		came_back.emit()
	if _is_pressed():
		_asked = 0.0
	if _asked <= BUFFER and _waited >= pause:
		_asked = INF
		_answer()


func reset() -> void:
	age = INF
	_asked = INF
	_waited = INF
	_comes_back = false


## s, for one that goes round by itself
func place_in_bar() -> float:
	return 0.0


## s until it beats by itself
func until_beat() -> float:
	return INF


func is_tense(from := TENSE, to := SLACK) -> bool:
	return age >= from and age < to


func is_trembling(to := SLACK) -> bool:
	return age >= to - TREMBLE and age < to


func is_hushed() -> bool:
	for taker in get_tree().get_nodes_in_group(HUSHES):
		if taker.is_here():
			return true
	return false


func _is_pressed() -> bool:
	return Input.is_action_just_pressed(ACTION) and _player.abilities.has(ACTION)


func _answer() -> void:
	if is_hushed():
		return
	_waited = 0.0
	_beat()
	_comes_back = true
	answered.emit()


func _beat() -> void:
	age = 0.0
	beat.emit()
