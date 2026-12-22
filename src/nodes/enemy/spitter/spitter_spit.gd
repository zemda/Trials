class_name SpitterSpit
extends Projectile

## until then its beak shows it (s)
var _leaves := INF
var _flown := 0.0

@onready var _head: Sprite2D = $Sprite2D


func _ready() -> void:
	super._ready()
	_head.visible = false


func _physics_process(delta: float) -> void:
	if not _head.visible:
		if _flown == 0.0:
			_leaves = SpitterStrike.leaves(velocity)
		_head.visible = _flown > _leaves - SpitterStrike.TICK * 0.5
		_flown += delta
	super._physics_process(delta)


func _extend_trail(delta: float) -> void:
	if _head.visible:
		super._extend_trail(delta)
