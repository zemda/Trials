class_name TryGuests
extends Node2D
## From every act that felled him one comes back, one after the other. They bow, and their lights go out in the same order.

@export var every := 0.55
@export var bows_for := 1.7
@export var goes_out := 0.22
@export var room: SubViewport

var _here: Array[TryGuest] = []
var _time := 0.0
var _all_there := 0.0


func welcome(falls_in: Dictionary[String, int]) -> void:
	send_away()
	_time = 0.0
	_all_there = 0.0
	for guest: TryGuest in get_children():
		if falls_in.get(ResourceUID.ensure_path(guest.act), 0) > 0:
			guest.come(room, _here.size() * every, _here.size())
			_here.append(guest)
			_all_there = maxf(_all_there, guest.arrives_at())


func send_away() -> void:
	for guest in _here:
		guest.put_away()
	_here.clear()


func lasts() -> float:
	return _all_there + bows_for + (_here.size() + 1) * goes_out if not _here.is_empty() else 0.0


func is_done() -> bool:
	return _time >= lasts()


func act_on(delta: float) -> void:
	_time += delta
	var bow := sin(clampf((_time - _all_there - 0.2) / (bows_for - 0.4), 0.0, 1.0) * PI)
	for i in _here.size():
		var left := 1.0 - (_time - _all_there - bows_for - i * goes_out) / goes_out
		_here[i].act_on(delta, bow, clampf(left, 0.0, 1.0))
