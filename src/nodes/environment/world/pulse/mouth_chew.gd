class_name MouthChew
extends Node

signal took
signal spat

const SUCK := 0.15
const CHEWING := 0.8
const CHEWS := 2
const FLIGHT := 0.45
const BEYOND := 20.0
const HOP := 10.0
const BOB := 5.0

var _show: Tween
var _player: Player
var _bite := 0.0


func is_busy() -> bool:
	return _show != null


func bite() -> float:
	return _bite


func take(player: Player, mouth: Mouth) -> void:
	_player = player
	_player.carry(Vector2.ZERO)
	took.emit()
	var body := player.body_rect()
	var feet := body.end.y - player.global_position.y
	var out := mouth.global_transform.basis_xform(Vector2.UP)
	var side := mouth.global_transform.x
	var half := mouth.wide * Mouth.CELL * 0.5
	var from := player.global_position
	var hold := from if mouth.throat == 0.0 else mouth.global_position - out * (mouth.throat * Mouth.CELL * 0.5)
	var way := 1.0 if (body.get_center() - mouth.global_position).dot(side) >= 0.0 else -1.0
	var land := mouth.global_position + side * way * (half + BEYOND)
	# a mouth overhead lets him drop, the others set him on their rim
	land.y = from.y if out.y > 0.5 else land.y - feet
	_show = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_show.tween_method(func(part: float) -> void: _player.global_position = from.lerp(hold, part), 0.0, 1.0, SUCK)
	_show.tween_method(_chewing.bind(hold, out), 0.0, 1.0, CHEWING)
	_show.tween_callback(spat.emit)
	_show.tween_method(_fly.bind(hold, land, out), 0.0, 1.0, FLIGHT)
	_show.tween_callback(release)


func release() -> void:
	if _show == null:
		return
	_show.kill()
	_show = null
	_bite = 0.0
	if _player.is_carried:
		_player.launch(Vector2.ZERO)


func _chewing(part: float, hold: Vector2, out: Vector2) -> void:
	_bite = absf(sin(part * CHEWS * PI))
	_player.global_position = hold + out * BOB * _bite


func _fly(part: float, hold: Vector2, land: Vector2, out: Vector2) -> void:
	var at := Vector2(lerpf(hold.x, land.x, part * part), lerpf(hold.y, land.y, sin(part * PI * 0.5)))
	_player.global_position = at + out * HOP * sin(part * PI)
