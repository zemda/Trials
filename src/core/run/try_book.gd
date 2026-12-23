class_name TryBook
extends RefCounted
## Where he fell most in this level, and from when to when that took him.


class Scene:
	var path := ""
	## level time
	var from := 0.0
	var to := 0.0
	var falls := 0

	func to_save() -> Array:
		return [path, from, to, falls]

	static func from_save(saved: Array) -> Scene:
		var scene := Scene.new()
		scene.path = saved[0]
		scene.from = saved[1]
		scene.to = saved[2]
		scene.falls = saved[3]
		return scene


## null before the first one is over
var dearest: Scene
## how often in each act
var falls_in: Dictionary[String, int] = {}
var _open: Scene


static func from_save(saved: Array) -> TryBook:
	var book := TryBook.new()
	book.dearest = Scene.from_save(saved[0]) if not saved[0].is_empty() else null
	book._open = Scene.from_save(saved[1]) if not saved[1].is_empty() else null
	book.falls_in.assign(saved[2])
	return book


func to_save() -> Array:
	return [dearest.to_save() if dearest != null else [], _open.to_save() if _open != null else [], falls_in]


## goes on with the open one when the run was left in it
func enter(path: String, time: float) -> void:
	if _open == null or _open.path != path:
		open(path, time)


func open(path: String, time: float) -> void:
	close(time)
	_open = Scene.new()
	_open.path = path
	_open.from = time


func fall() -> void:
	if _open != null:
		_open.falls += 1
		falls_in[_open.path] = falls_in.get(_open.path, 0) + 1


## the first of two that cost him the same stays, the longest while none has cost him anything
func close(time: float) -> void:
	if _open == null:
		return
	_open.to = time
	if dearest == null or _open.falls > dearest.falls or dearest.falls == 0 and _open.to - _open.from > dearest.to - dearest.from:
		dearest = _open
	_open = null
