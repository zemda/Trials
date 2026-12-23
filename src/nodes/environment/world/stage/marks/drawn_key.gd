class_name DrawnKey
extends Sprite2D
## The key that plays a scene again, chalked on the wall when somebody plays it for the first time.

@export var stage: TakeStage
## s for one stroke
@export var stroke := 0.16

var _time := 0.0


func _ready() -> void:
	set_process(false)
	stage.cast.round_began.connect(_on_round_began)


func _on_round_began() -> void:
	set_process(frame < hframes - 1)


func _process(delta: float) -> void:
	_time += delta
	frame = mini(int(_time / stroke), hframes - 1)
	set_process(frame < hframes - 1)
