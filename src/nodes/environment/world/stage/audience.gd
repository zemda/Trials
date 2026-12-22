class_name Audience
extends Node2D
## The dead who watch. For each of his deaths one more comes in.

## how many are there before he has died once
@export var regulars := 17
## they get up for a good take, without one somebody calls them
@export var stage: TakeStage

var _rows: Array[AudienceRow] = []

@onready var _roses: CPUParticles2D = $Roses


func _ready() -> void:
	_rows.assign(find_children("*", "AudienceRow"))
	var record := GameManager.session.record
	for i in regulars + record.total_deaths():
		_seat_one(true)
	record.death_added.connect(_seat_one)
	if stage != null:
		stage.played.connect(rise)
		stage.began.connect(sit_down)


func _physics_process(delta: float) -> void:
	for row in _rows:
		row.look_at_him(GameManager.get_player().global_position, delta)


func _seat_one(at_once := false) -> void:
	for i in _rows.size():
		var row := _rows[(i + _fullest()) % _rows.size()]
		if row.has_room():
			row.seat_one(at_once)
			return


## they spread over the rows
func _fullest() -> int:
	var next := 0
	for i in _rows.size():
		if _rows[i].taken / float(_rows[i].seats) < _rows[next].taken / float(_rows[next].seats):
			next = i
	return next


func rise() -> void:
	for row in _rows:
		row.stand_up(GameManager.get_player().global_position)
	_roses.restart()


func sit_down() -> void:
	for row in _rows:
		row.sit_down()
