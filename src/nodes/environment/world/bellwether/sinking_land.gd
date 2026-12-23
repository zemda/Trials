class_name SinkingLand
extends Node2D

signal tore
signal gave_way(at: Vector2)

const DEEP := 160.0
const CREEPS := 4.0
const FALLS := 320.0
const HEARD := 1800.0
const FOAM := Color(0.85, 0.93, 0.95)

## px a second
@export var speed := 176.0
## px the front goes
@export var runs_to := 800.0
## seconds a piece shudders before it goes
@export var holds := 0.4

var _pieces: Array[Node2D] = []
var _places := PackedVector2Array()
var _since := PackedFloat32Array()
var _front := 0.0


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	for piece: Node2D in get_children():
		piece.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
		# the foam runs over it
		piece.show_behind_parent = true
		_pieces.append(piece)
		_places.append(piece.position)
	_since.resize(_pieces.size())
	var sound := SoundCue.under(self, HEARD)
	tore.connect(sound.say.bind(&"land_rips"))
	gave_way.connect(sound.say_at.bind(&"land_goes"))
	reset()


func reset() -> void:
	set_physics_process(false)
	_front = 0.0
	_since.fill(0.0)
	for i in _pieces.size():
		_pieces[i].position = _places[i]
		_pieces[i].visible = true
		_pieces[i].reset_physics_interpolation()
	queue_redraw()


func go() -> void:
	set_physics_process(true)
	tore.emit()


func _physics_process(delta: float) -> void:
	_front = minf(_front + speed * delta, runs_to)
	var done := _front >= runs_to
	for i in _pieces.size():
		if _places[i].x > _front or not _pieces[i].visible:
			done = done and not _pieces[i].visible
			continue
		if _since[i] == 0.0:
			gave_way.emit(global_position + _places[i])
		_since[i] += delta
		var falls := maxf(_since[i] - holds, 0.0)
		var deep := CREEPS * minf(_since[i] / holds, 1.0) + 0.5 * FALLS * falls * falls
		_pieces[i].position = _places[i] + Vector2(0.0, minf(deep, DEEP))
		_pieces[i].visible = deep < DEEP
		done = done and not _pieces[i].visible
	queue_redraw()
	if done:
		set_physics_process(false)


func _draw() -> void:
	if not is_physics_processing():
		return
	for i in 4:
		var x := _front - i * 7.0
		var high := 64.0 - i * 14.0
		draw_line(Vector2(x, 0.0), Vector2(x + 3.0, -high), Color(FOAM, 1.0 - i * 0.22), 2.0)
	draw_line(Vector2(maxf(_front - 96.0, 0.0), 0.0), Vector2(_front, 0.0), Color(FOAM, 0.6), 2.0)
