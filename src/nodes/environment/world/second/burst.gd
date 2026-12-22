class_name Burst
extends Node2D
## heard and felt in the tick its room's time first runs, under a piece in the tick that one comes to its end

@export var shake_strength := 3.0
@export var shake_time := 0.35

var _ticks := 0
var _at := 1

@onready var _sound: AudioStreamPlayer2D = $Sound
@onready var _dust := get_node_or_null(^"Dust") as CPUParticles2D


func _ready() -> void:
	RoomClock.around(self).moved.connect(_on_moved)
	if _dust != null:
		WorldLaw.of(self).flow_changed.connect(func(flow: int) -> void: _dust.speed_scale = absi(flow))


func fit(extent: Vector2) -> void:
	if _dust != null:
		_dust.emission_rect_extents = extent / 2.0


func ends(tick: int) -> void:
	_at = tick


func _on_moved(ticks: int) -> void:
	if _dust != null:
		_dust.visible = ticks >= _at
	if _ticks < _at and ticks >= _at:
		_sound.play()
		if _dust != null:
			_dust.restart()
		GameManager.get_player().camera.shake(shake_strength, shake_time)
	_ticks = ticks
