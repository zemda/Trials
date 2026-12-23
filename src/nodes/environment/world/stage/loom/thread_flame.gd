class_name ThreadFlame
extends Node2D
## An open flame. The thread that hangs into it is gone at once.

signal caught

@export var threads: Array[HeelThread] = []
## px round its middle
@export var reach := 12.0

@onready var _ash: CPUParticles2D = $Ash
@onready var _light: Node2D = $Light


func _ready() -> void:
	# after the threads have followed
	process_physics_priority = -4


func _physics_process(_delta: float) -> void:
	for thread in threads:
		if thread.away_from(global_position) <= reach:
			_scatter(thread.global_position, thread.along(INF))
			thread.burn()
			caught.emit()


func _process(_delta: float) -> void:
	var time := Time.get_ticks_msec() / 1000.0
	_light.scale = Vector2(1.0 + 0.05 * sin(time * 17.0), 1.0 + 0.09 * sin(time * 11.0) + 0.05 * sin(time * 23.0))


func _scatter(from: Vector2, to: Vector2) -> void:
	_ash.global_position = (from + to) / 2.0
	_ash.global_rotation = (to - from).angle()
	_ash.emission_rect_extents.x = from.distance_to(to) / 2.0
	_ash.restart()
