class_name Crowd
extends Node
## The people of stone on the terraces far behind. Every time he looks away each of them comes one place nearer.

const LOOK := &"look"
const EYES := &"eyes"
const THERE := &"there"
## longer in the dark than anybody needs
const LONG_AGO := 60.0

## from the farthest to the nearest, everybody has one child in each of them
@export var rows: Array[Node2D]
## s of dark before somebody goes, a different one for each
@export var hurry := Vector2(0.25, 0.7)
## s until the light has left somebody, and until the dark has taken and given back who goes
@export var fade := 0.25

var _gaze: PlayerGaze
var _at := PackedByteArray()
var _dark := PackedFloat32Array()
# 1 when it is not at the front yet
var _goes := PackedByteArray()


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	_at.resize(rows[0].get_child_count())
	_dark.resize(_at.size())
	_goes.resize(_at.size())
	reset()


func _physics_process(delta: float) -> void:
	if _gaze == null:
		_gaze = PlayerGaze.of(self)
		return
	for i in _at.size():
		var person := _person(i)
		var plane := person.get_viewport() as VistaPlane
		if not _gaze.sees(person.global_position + plane.view_center() * (1.0 - plane.near_scale)):
			_wait(i, delta)
			continue
		if _dark[i] > 0.0:
			_dark[i] = 0.0
			_goes[i] = int(_at[i] < rows.size() - 1)
			person.set_instance_shader_parameter(LOOK, 1.0)
			person.set_instance_shader_parameter(THERE, 1.0)
		person.set_instance_shader_parameter(EYES, plane.behind(_gaze.eyes()))


func reset() -> void:
	for i in _at.size():
		for row in rows:
			(row.get_child(i) as Node2D).hide()
		_at[i] = 0
		_goes[i] = 0
		_dark[i] = LONG_AGO
		_appear(i)


func _person(i: int) -> Node2D:
	return rows[_at[i]].get_child(i)


func _wait(i: int, delta: float) -> void:
	var before := _dark[i]
	var arrives := lerpf(hurry.x, hurry.y, fmod(i * 0.618, 1.0)) + fade
	if before > arrives + fade:
		return
	_dark[i] += delta
	if before < fade:
		_person(i).set_instance_shader_parameter(LOOK, maxf(1.0 - _dark[i] / fade, 0.0))
	if _goes[i] == 0:
		return
	if before <= arrives and _dark[i] > arrives:
		_person(i).hide()
		_at[i] += 1
		_appear(i)
	_person(i).set_instance_shader_parameter(THERE, minf(absf(_dark[i] - arrives) / fade, 1.0))


func _appear(i: int) -> void:
	var person := _person(i)
	person.set_instance_shader_parameter(LOOK, 0.0)
	person.set_instance_shader_parameter(THERE, 1.0)
	person.show()
