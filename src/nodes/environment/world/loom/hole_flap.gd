class_name HoleFlap
extends StaticBody2D
## Two leaves over a hole. They give way to who comes from below and are shut again under him.

@export_range(2, 8) var tiles := 3
@export_range(0.0, 120.0) var opens := 82.0
@export var swing_time := 0.09
@export var shut_time := 0.16

var _swing: Tween

@onready var _leaves: Array[Node2D] = [$Left, $Right]


func _ready() -> void:
	var wide := tiles * 16.0
	($Shape.shape as RectangleShape2D).size.x = wide
	($Below/Shape.shape as RectangleShape2D).size.x = wide
	for i in 2:
		var side := i * 2.0 - 1.0
		_leaves[i].position.x = side * wide * 0.5
		_leaves[i].scale.x = -side * wide * 0.5 / ($Left/Leaf as Sprite2D).texture.get_width()


func _turn(degrees: float, time: float, ease_type: Tween.EaseType) -> void:
	if _swing != null:
		_swing.kill()
	_swing = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(ease_type)
	for leaf in _leaves:
		_swing.tween_property(leaf, ^"rotation", -deg_to_rad(degrees) * signf(leaf.scale.x), time)


func _on_below_body_entered(_body: Node2D) -> void:
	_turn(opens, swing_time, Tween.EASE_OUT)
	($Cue as SoundCue).say(&"flap")


func _on_below_body_exited(_body: Node2D) -> void:
	_turn(0.0, shut_time, Tween.EASE_IN)
	($Cue as SoundCue).say(&"flap", 0.6)
