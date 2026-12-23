class_name SinkingLand
extends Node2D

signal tore
signal gave_way(at: Vector2)

const CREEPS := 4.0
const FALLS := 320.0
const HEARD := 1800.0
const GOES_HEARD := 900.0
const SURGE := preload("res://assets/sprites/world/bellwether/low_ground/1_3_surge.svg")
const CREST := Vector2(92.0, 32.0)
const ROLLS := 9.0

## px a second
@export var speed := 176.0
## px the front goes
@export var runs_to := 800.0
## seconds a piece shudders before it goes
@export var holds := 0.4
## px a piece goes down until the water is over it
@export var deep := 160.0

var _pieces: Array[Node2D] = []
var _places := PackedVector2Array()
var _since := PackedFloat32Array()
var _front := 0.0
var _rolled := 0.0
var _surge := Sprite2D.new()


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	for piece: Node2D in get_children():
		piece.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
		_pieces.append(piece)
		_places.append(piece.position)
	_since.resize(_pieces.size())
	var sound := SoundCue.under(self, HEARD)
	tore.connect(sound.say.bind(&"land_rips"))
	gave_way.connect(SoundCue.under(self, GOES_HEARD).say_at.bind(&"land_goes"))
	_surge.texture = SURGE
	_surge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_surge.hframes = 4
	_surge.centered = false
	_surge.offset = -CREST
	_surge.z_index = 2
	add_child(_surge, false, Node.INTERNAL_MODE_BACK)
	reset()


func reset() -> void:
	set_physics_process(false)
	_front = 0.0
	_since.fill(0.0)
	for i in _pieces.size():
		_pieces[i].position = _places[i]
		_pieces[i].visible = true
		_pieces[i].reset_physics_interpolation()
	_rolled = 0.0
	_surge.visible = false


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
		var sunk := CREEPS * minf(_since[i] / holds, 1.0) + 0.5 * FALLS * falls * falls
		_pieces[i].position = _places[i] + Vector2(0.0, minf(sunk, deep))
		_pieces[i].visible = sunk < deep
		done = done and not _pieces[i].visible
	_roll(delta)
	if done:
		_surge.visible = false
		set_physics_process(false)


func _roll(delta: float) -> void:
	_rolled += delta
	_surge.position.x = _front
	_surge.frame = int(_rolled * ROLLS) % _surge.hframes
	_surge.modulate.a = move_toward(_surge.modulate.a, 0.0 if _front >= runs_to else 1.0, 2.5 * delta)
	if not _surge.visible:
		_surge.modulate.a = 0.0
		_surge.visible = true
		_surge.reset_physics_interpolation()
