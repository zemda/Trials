class_name Audience
extends Node2D
## The dead who watch. For each of his deaths one more comes in.

signal rose
signal laughed

## how many are there before he has died once
@export var regulars := 17
## how many come for somebody who has not died once
@export var for_flawless := 0
## they get up for a good take, without one somebody calls them
@export var stage: TakeStage

var _rows: Array[AudienceRow] = []

@onready var _roses: CPUParticles2D = $Roses


func _ready() -> void:
	_rows.assign(find_children("*", "AudienceRow"))
	for row in _rows:
		row.hang(global_transform)
	_roses.position = global_transform * _roses.position
	var record := GameManager.session.record if GameManager.session != null else RunRecord.new()
	for i in regulars + record.total_deaths():
		_seat_one(true)
	record.death_added.connect(_seat_one)
	if stage != null:
		stage.played.connect(rise)
		stage.began.connect(sit_down)
		if not stage.is_node_ready():
			await stage.ready
		for puppet in stage.cast.puppets:
			puppet.lost_floor.connect(laughed.emit)


func _physics_process(delta: float) -> void:
	for row in _rows:
		row.look_at_him(GameManager.get_player().global_position, delta)


## he comes in
func welcome() -> void:
	if GameManager.session.record.total_deaths() == 0:
		for i in for_flawless:
			_seat_one(true)
		for_flawless = 0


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
	rose.emit()


func sit_down() -> void:
	for row in _rows:
		row.sit_down()
