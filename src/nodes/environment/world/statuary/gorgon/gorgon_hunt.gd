class_name GorgonHunt
extends Node
## Which of her snakes bites him next, and when.

## s after her eyes shut until the first shadow, and from one shadow to the next
@export_range(0.0, 2.0, 0.05) var first_after := 0.1
@export_range(0.1, 4.0, 0.05) var next_after := 1.3
## px he has to go before they aim, from where he came in, lives again or has hit her
@export_range(4.0, 64.0, 1.0) var first_step := 16.0
## and then so many s more
@export_range(1.0, 5.0, 0.05) var first_bite := 1.2
## the first after he has come in, died or hit her gives him so much more time
@export_range(1.0, 4.0, 0.1) var first_slower := 2.0
## once some snakes are stone one of the others no longer hangs still, s after her eyes opened its shadow falls
@export_range(0.0, 1.5, 0.05) var bold_after := 0.4

## bites while she looks
var bold: GorgonSnake
## bites alone
var guard: GorgonSnake

var _player: Player
var _snakes: Array[GorgonSnake] = []
var _to_bite := 0.0
var _calm_for := 0.0
var _waits := true
var _stood_at := INF
var _last: GorgonSnake
var _has_bitten := false


func begin(snakes: Array[GorgonSnake]) -> void:
	_player = GameManager.get_player()
	_snakes = snakes
	for snake in _snakes:
		snake.bitten.connect(_on_bitten)


func rest() -> void:
	_last = null
	bold = null
	_waits = true
	_stood_at = INF
	_calm_for = first_bite
	_to_bite = 0.0
	_has_bitten = false


## he has not taken a step yet
func is_waiting() -> bool:
	return _waits


func on_opened() -> void:
	_to_bite = bold_after


func on_closed() -> void:
	_to_bite = first_after


func step(delta: float, eyes: Mask) -> void:
	if _waits:
		if is_inf(_stood_at):
			_stood_at = _player.global_position.x
		if absf(_player.global_position.x - _stood_at) < first_step:
			return
		_waits = false
	_calm_for -= delta
	_to_bite -= delta
	if maxf(_to_bite, _calm_for) > 0.0 or _player.is_dead:
		return
	var snake := bold if eyes.look.is_open else nearest()
	if snake == null or not snake.is_feeling():
		return
	var takes := snake.aims_for * (1.0 if _has_bitten else first_slower)
	if eyes.left - (0.0 if eyes.look.is_open else eyes.stirs_for) < takes + snake.falls_for:
		return
	_to_bite = next_after
	_last = snake
	snake.bite(_player.body_rect().get_center() + Vector2(0.0, _player.body_rect().size.y * 0.5), takes)


## not the same twice while there is another
func nearest() -> GorgonSnake:
	if guard != null:
		return guard
	var best: GorgonSnake = null
	var least := INF
	for snake in _snakes:
		if snake.is_stone or not snake.is_feeling():
			continue
		var away := absf(snake.global_position.x - _player.global_position.x) + (2000.0 if snake == _last else 0.0)
		if away < least:
			least = away
			best = snake
	return best


func _on_bitten() -> void:
	_has_bitten = true
	_player.camera.shake(3.0, 0.2)
