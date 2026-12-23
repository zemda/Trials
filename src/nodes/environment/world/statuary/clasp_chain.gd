class_name ClaspChain
extends Node2D
## The chain a clasp holds. It shows from the start what the clasp is for and runs off through its rings once that lets go.

signal let_go
signal gone

## from the clasp to what it holds, from here
@export var points := PackedVector2Array([Vector2.ZERO, Vector2(0.0, -96.0)])
@export var channel := ""
## px/s, the spears it holds break when it is gone if their delay is its length by this
@export var speed := 900.0

var _input: SwitchInput
var _length := 0.0
var _ran := 0.0

@onready var _line: Line2D = $Line


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	for i in range(1, points.size()):
		_length += points[i - 1].distance_to(points[i])
	_input = SwitchInput.new(self)
	_input.channel = channel
	_hang(true)


func _physics_process(delta: float) -> void:
	if _ran == 0.0:
		if not _input.wanted():
			return
		let_go.emit()
	_ran += speed * delta
	if _ran < _length:
		_line.points = _rest()
	else:
		_hang(false)
		gone.emit()


func reset() -> void:
	_hang(not _input.snapshot())


func _hang(on: bool) -> void:
	_ran = 0.0
	_line.visible = on
	_line.points = points
	set_physics_process(on)


## what has not gone through the last ring yet
func _rest() -> PackedVector2Array:
	var left := _ran
	for i in range(1, points.size()):
		var part := points[i - 1].distance_to(points[i])
		if left < part:
			var rest := points.slice(i - 1)
			rest[0] = points[i - 1].lerp(points[i], left / part)
			return rest
		left -= part
	return PackedVector2Array()
