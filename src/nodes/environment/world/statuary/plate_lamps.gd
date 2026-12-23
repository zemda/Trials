extends Node2D
## a lamp for each weight its plate asks for

const LAMP: Texture2D = preload("res://assets/sprites/world/statuary/weight_lamp.svg")
## px between two lamps
const APART := 20.0

## empty is the plate it stands on
@export var plate: SwitchPlate
@export var is_quiet := false

var _lamps: Array[Sprite2D] = []
var _weight := 0

@onready var _sound := SoundCue.under(self, 900.0)


func _ready() -> void:
	if plate == null:
		plate = get_parent()
	for i in plate.needs:
		var lamp := Sprite2D.new()
		lamp.texture = LAMP
		lamp.hframes = 2
		lamp.position.x = (i - (plate.needs - 1) * 0.5) * APART
		add_child(lamp)
		_lamps.append(lamp)


func show_weight(weight: int) -> void:
	if weight > _weight and not is_quiet:
		_sound.say(&"lantern_lit")
	_weight = weight
	_light()


func show_on(_on: bool) -> void:
	_light()


func _light() -> void:
	# a clasp keeps them all lit
	var kept := plate.latch and plate.is_on()
	for i in _lamps.size():
		_lamps[i].frame = 1 if kept or i < _weight else 0
