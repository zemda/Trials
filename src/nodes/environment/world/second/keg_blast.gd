class_name KegBlast
extends RoomPaint
## the fire of the keg it stands on, with its planks and its light, by the time since that last went off

@export var planks: CanvasItem
@export var light: PointLight2D
## seconds until nothing of it is left
@export var lasts := 2.2
## seconds in which its light goes down to a third
@export var glows := 0.14

@onready var _fire := get_parent() as CanvasItem
@onready var _keg := _fire.get_parent() as Keg
@onready var _bright := light.energy


func _show(seconds: float) -> void:
	var since := seconds - snappedf(_keg.delay, 1.0 / Engine.physics_ticks_per_second)
	if _keg.every > 0.0 and since > 0.0:
		since = fmod(since, _keg.every)
	_fire.visible = since >= 0.0 and since < lasts
	if _fire.visible:
		super(since)
		(planks.material as ShaderMaterial).set_shader_parameter(CLOCK, since)
		light.energy = _bright * exp(-since / glows)
