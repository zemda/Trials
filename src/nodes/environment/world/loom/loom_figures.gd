class_name LoomFigures
extends Node2D
## Looks at him while he weaves. In a picture that shows him he appears where he was as soon as the cloth has come so far, and of every strip his highest flight is kept.

## px from one figure to the next
@export var every := 64.0

var _seen := {}
var _waiting: Array[WovenFigure] = []
var _pool: Array[WovenFigure] = []
var _used := 0
var _best: Array[Dictionary] = [{}, {}, {}]
var _cloth: LoomCloth
var _player: Player


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	_cloth = owner
	_player = GameManager.get_player()


func reset() -> void:
	_seen.clear()
	_waiting.clear()
	_used = 0
	for each in _pool:
		each.hide()
	for each in _best:
		each.clear()


## per strip where he was over the hem and his points, empty where he has not been
func best() -> Array[Dictionary]:
	return _best.duplicate(true)


func _physics_process(_delta: float) -> void:
	for i in range(_waiting.size() - 1, -1, -1):
		if _is_woven(_waiting[i].position):
			_waiting[i].show()
			_waiting.remove_at(i)
	var level := _cloth.his_level()
	if level < 0 or level >= _cloth.ways.size() or _player.is_dead:
		return
	var at := to_local(_player.global_position)
	var spot := Vector2i(int(at.x / every), level)
	if _seen.has(spot):
		return
	_seen[spot] = true
	var up := -at.y - level * _cloth.strip * _cloth.cell
	var is_best: bool = up > _best[level].get("up", -1.0)
	if not is_best and not _cloth.shows_him:
		return
	var points := WovenFigure.taken(_player)
	if is_best:
		_best[level] = {"up": up, "at": at.round(), "points": points}
	if _cloth.shows_him:
		_wait_for(at, points)


func _wait_for(at: Vector2, points: PackedVector2Array) -> void:
	if _used == _pool.size():
		var made := WovenFigure.new()
		_pool.append(made)
		add_child(made)
	var figure := _pool[_used]
	_used += 1
	figure.hide()
	figure.position = at.round()
	figure.points = points
	_waiting.append(figure)


func _is_woven(at: Vector2) -> bool:
	var row := int(-at.y / _cloth.cell)
	var strip := row / _cloth.strip
	return _cloth.is_laid(strip, row % _cloth.strip, at.x if _cloth.ways[strip] > 0 else _cloth.extent().x - at.x)
