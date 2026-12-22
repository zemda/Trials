class_name HeartBand
extends Node2D
## plays to his heart, one of its notes for each beat of the bar, and makes room for the long jaws before they come

## the heart shook what carries them
signal jolted

const FRAMES := 40
const LOOPS := 2.0
const DUCKS := 0.12
const CROWDS := 0.3
const FAR := 74.0
const HOP := 3.0
const STEP := 0.2

## px risen, px to the side they stand there
@export var places := PackedVector2Array([Vector2.ZERO])

var _players: Array[Sprite2D] = []
var _slots := PackedFloat32Array()
var _notes: Array[AudioStreamPlayer2D] = []
var _from := 0.0
var _jolted_at := 0.0

@onready var _heart := Heartbeat.of(self) as HeartClock


func _ready() -> void:
	_from = global_position.y
	_heart.struck.connect(_strike)
	for child in get_children():
		if child is Sprite2D:
			_players.append(child)
			_slots.append((child as Sprite2D).position.x)
		elif child is AudioStreamPlayer2D:
			_notes.append(child)


func _process(_delta: float) -> void:
	var risen := _from - global_position.y
	var aside := _aside(risen)
	var walks := not is_zero_approx(aside) and absf(aside) < FAR
	var ducks := smoothstep(0.0, 0.1, _heart.age) * (1.0 - smoothstep(0.7, 0.9, _heart.age))
	var beat := int(_heart.place_in_bar() / _heart.bar * LOOPS * FRAMES) % FRAMES
	position.x = aside
	scale.y = 1.0 - DUCKS * ducks
	for index in _players.size():
		var player := _players[index]
		player.frame = beat
		player.position.x = _slots[index] * (1.0 - CROWDS * absf(aside) / FAR)
		player.position.y = -absf(sin(risen * STEP + index)) * HOP if walks else 0.0


func _aside(risen: float) -> float:
	for index in range(1, places.size()):
		if risen < places[index].x:
			var before := places[index - 1]
			return remap(risen, before.x, places[index].x, before.y, places[index].y)
	return places[-1].y


func _strike() -> void:
	var beat := _heart.beats.find(_heart.place_in_bar())
	if can_process() and beat >= 0 and beat < _notes.size():
		_notes[beat].play()
	if not is_equal_approx(global_position.y, _jolted_at):
		_jolted_at = global_position.y
		jolted.emit()
