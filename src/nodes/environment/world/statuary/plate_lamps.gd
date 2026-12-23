extends Node2D
## a lamp for each weight its plate asks for

const LAMP: Texture2D = preload("res://assets/sprites/world/statuary/weight_lamp.svg")
## px between two lamps
const APART := 20.0

var _lamps: Array[Sprite2D] = []
var _weight := 0

@onready var _plate: SwitchPlate = get_parent()
@onready var _sound := SoundCue.under(self, 900.0)


func _ready() -> void:
	for i in _plate.needs:
		var lamp := Sprite2D.new()
		lamp.texture = LAMP
		lamp.hframes = 2
		lamp.position.x = (i - (_plate.needs - 1) * 0.5) * APART
		add_child(lamp)
		_lamps.append(lamp)


func show_weight(weight: int) -> void:
	if weight > _weight:
		_sound.say(&"lantern_lit")
	_weight = weight
	_light()


func show_on(_on: bool) -> void:
	_light()


func _light() -> void:
	# a clasp keeps them all lit
	var kept := _plate.latch and _plate.is_on()
	for i in _lamps.size():
		_lamps[i].frame = 1 if kept or i < _weight else 0
