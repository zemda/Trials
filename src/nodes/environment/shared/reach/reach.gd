class_name Reach
extends Node
## The node it is under works only while he is in here, away from him it sleeps.

signal entered
signal left

## world px
@export var area := Rect2()

var _inside := false
var _told := false


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _physics_process(_delta: float) -> void:
	var player := GameManager.get_player()
	# a level started on its own has him one tick later
	if not player.is_node_ready():
		return
	var inside := area.has_point(player.global_position)
	if inside == _inside and _told:
		return
	_inside = inside
	_told = true
	get_parent().process_mode = Node.PROCESS_MODE_INHERIT if inside else Node.PROCESS_MODE_DISABLED
	(entered if inside else left).emit()
