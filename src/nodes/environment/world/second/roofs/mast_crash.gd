extends Node2D
## he comes into the act with the mast: it hits the deck beside him, and what flies up stops with him

## px he may be away from it
const NEAR := 240.0
## seconds, when the dark opens and how long it flies before the law holds it
const OPENS := 0.12
const FLIES := 0.45

var _flow := 0

@onready var _clouds: Array[CPUParticles2D] = [$Dust, $Splinters]
@onready var _sound: AudioStreamPlayer2D = $Sound


func _ready() -> void:
	GameManager.level_loaded.connect(_on_level_loaded)
	WorldLaw.of(self).flow_changed.connect(func(flow: int) -> void: _flow = absi(flow))
	set_physics_process(false)


func _physics_process(_delta: float) -> void:
	for cloud in _clouds:
		cloud.speed_scale = _flow


func _on_level_loaded() -> void:
	await get_tree().create_timer(OPENS).timeout
	var player := GameManager.get_player()
	if player.global_position.distance_to(global_position) > NEAR:
		return
	_sound.play()
	player.camera.shake(8.0, 0.5)
	for cloud in _clouds:
		cloud.restart()
	await get_tree().create_timer(FLIES).timeout
	set_physics_process(true)
