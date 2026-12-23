class_name FoldLips
extends Node2D
## a pair of lips that hang from a ceiling

const LEAN := 0.34
const SHUT := 0.5

## how far they hang over to one side, -1 to 1
var lean := 0.0:
	set(value):
		lean = value
		_hang()
## 1 is shut, below 0 they gape
@export_range(-1.0, 1.0) var shut := 0.0:
	set(value):
		shut = value
		if is_node_ready():
			_hang()

var _chew: Tween

@onready var _left: Node2D = $Left
@onready var _right: Node2D = $Right
@onready var _left_light: Node2D = $Left/Light
@onready var _right_light: Node2D = $Right/Light


func _ready() -> void:
	_hang()


func light(left: bool, right: bool) -> void:
	_left_light.visible = left
	_right_light.visible = right


func gulp() -> void:
	_move_to(1.0, 0.16)


func spit() -> void:
	shut = -0.8
	_move_to(shut, 0.12)
	_chew.tween_property(self, ^"shut", 0.8, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _move_to(to: float, seconds: float) -> void:
	if _chew != null:
		_chew.kill()
	_chew = create_tween()
	_chew.tween_property(self, ^"shut", to, seconds).set_trans(Tween.TRANS_QUAD)


func _hang() -> void:
	_left.rotation = -lean * LEAN - shut * SHUT
	_right.rotation = -lean * LEAN + shut * SHUT
