class_name WovenHerd
extends Node2D
## Houses that walk over a strip one after the other, from the edge of the cloth to the other one. Its place is the left end of the floor they walk on.

## strips that have to be finished before the first one comes
@export var comes_after := 1
## 1 walks to the right
@export var way := 1
## px/s
@export var speed := 96.0
## seconds from one to the next
@export var every := 3.0
## seconds the first one has already walked
@export var ahead := 0.0

var _time := 0.0
var _houses: Array[WovenHouse] = []
var _picture: LoomPicture


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	_houses.assign(get_children())
	_picture = get_parent()
	reset()


func reset() -> void:
	_time = ahead
	_walk()


func _physics_process(delta: float) -> void:
	if _picture.cloth.done >= comes_after:
		_time += delta
		_walk()


## with enough of them the first one is gone before it has to come again
func _walk() -> void:
	var round_time := every * _houses.size()
	for i in _houses.size():
		var wide := _houses[i].tiles * 16.0
		var time := _time - i * every
		var x := fmod(time, round_time) * speed if time > 0.0 else 0.0
		var span := _picture.cloth.extent().x
		_houses[i].walk_to(x - wide if way > 0 else span - x)
