class_name StoneOnlookers
extends Node2D
## people on the terraces behind a square, every face to him, a terrace nearer each time he has looked away

## s he has to look away, a glance is not enough
@export var patience := 0.5
## px from one terrace down to the next
@export var drop := 64.0
## the lowest a person comes, local y of the nearest terrace
@export var nearest := 192.0

var _away := 0.0
## he has seen them since they last came nearer
var _watched := false
var _homes: PackedVector2Array = []
var _gaze: PlayerGaze
var _player: Player

@onready var _people: Array[Node] = $People.get_children()
@onready var _feet: AudioStreamPlayer2D = $Feet
@onready var _screen: VisibleOnScreenNotifier2D = $Screen


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	_gaze = PlayerGaze.of(self)
	_player = GameManager.get_player()
	for person: Node2D in _people:
		_homes.append(person.position)
	reset()


func _physics_process(delta: float) -> void:
	if not _screen.is_on_screen() or not is_instance_valid(_player):
		return
	if _gaze.sees(_screen.global_position + _screen.rect.get_center()):
		_watched = true
		_away = 0.0
		return
	_away += delta
	if _watched and _away > patience:
		_come_nearer()


func reset() -> void:
	_away = 0.0
	_watched = false
	for i in _homes.size():
		var person := _people[i] as Sprite2D
		person.position = _homes[i]
		# he starts to their left
		person.flip_h = true
		person.reset_physics_interpolation()


func _come_nearer() -> void:
	_watched = false
	var moved := false
	for person: Sprite2D in _people:
		person.flip_h = _player.global_position.x < person.global_position.x
		if person.position.y + drop <= nearest:
			person.position.y += drop
			person.reset_physics_interpolation()
			moved = true
	if moved:
		_feet.play()
