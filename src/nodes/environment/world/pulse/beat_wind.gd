class_name BeatWind
extends WindZone
## blows for `on_time` after each beat of its heart

## how much of it shows while it is calm, so the place is seen before it blows
const HAIRS := 0.12

var _age := INF


func _ready() -> void:
	super()
	# before every heart, so a beat finds it aged and starts it over
	process_physics_priority = -4
	Heartbeat.of(self).beat.connect(_on_beat)
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > on_time:
		_age = INF
		set_physics_process(false)


func reset() -> void:
	super()
	_age = INF
	set_physics_process(false)


func signed_envelope(frame: int) -> float:
	var ticks := _age * Engine.physics_ticks_per_second + frame - Engine.get_physics_frames()
	return _level(ticks, 0, 0.0) if ticks >= 0.0 and ticks < _on_ticks else 0.0


func look_at_time(t: float) -> Vector2:
	return Vector2(maxf(signed_envelope(floori(t)), HAIRS), 1.0)


func _on_beat() -> void:
	_age = 0.0
	set_physics_process(true)
