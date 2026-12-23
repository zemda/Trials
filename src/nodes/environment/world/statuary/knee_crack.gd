class_name KneeCrack
extends SoundCue
## the knee of the one that gets up behind him, all he hears of it before it walks

var _is_up := false

@onready var _figure: StoneFigure = get_parent()


func _physics_process(_delta: float) -> void:
	var up := _figure.risen > 0.0
	if up and not _is_up:
		say(&"crack")
	_is_up = up
