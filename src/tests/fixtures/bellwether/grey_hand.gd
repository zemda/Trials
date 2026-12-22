class_name GreyHand
extends Node2D

signal fell

const THICK := 11.0
const DEEP := 248.0
const BODY := Vector2(7.0, 31.0)

@export var hears := 320.0
@export var length := 256.0
@export var rises := 0.6
@export var falls := 0.15
@export var lies := 2.4
@export var sinks := 0.5

var listens := false:
	set(value):
		listens = value
		visible = value

var _since := -1.0
var _side := 1.0
var _holds := false
var _reach := 0.0

@onready var _deck: CollisionShape2D = $Deck/Shape


func _ready() -> void:
	add_to_group(BellWave.HEARERS)
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	reset()


func reset() -> void:
	_since = -1.0
	_holds = false
	_reach = length
	_carry(false)


func ring_passes(from: Vector2, was: float, now: float, what: BellWave.Call) -> bool:
	var far := absf(global_position.x - from.x)
	if listens and _since < 0.0 and far < minf(hears, what.reach) and BellWave.passes(from, was, now, Vector2(global_position.x, 0.0)):
		_since = 0.0
		_side = signf(from.x - global_position.x)
	return false


func is_lying() -> bool:
	return _since >= rises + falls and _since < rises + falls + lies


# does not let go any more
func hold() -> void:
	_holds = true


func _physics_process(delta: float) -> void:
	queue_redraw()
	if _since < 0.0:
		return
	var was := _since
	if _holds and is_lying():
		_reach = move_toward(_reach, length + 24.0, 60.0 * delta)
		_carry(true)
		return
	_since += delta
	if _since < rises + falls + 0.001 + delta:
		for part in 5:
			_strike(lerpf(was, _since, part / 4.0))
	if was < rises + falls and _since >= rises + falls:
		_carry(true)
		fell.emit()
	if _since >= rises + falls + lies:
		_carry(false)
	if _since >= rises + falls + lies + sinks:
		_since = -1.0


func _carry(on: bool) -> void:
	_deck.set_deferred("disabled", not on)
	(_deck.shape as RectangleShape2D).size = Vector2(_reach, 12.0)
	_deck.position = Vector2(_reach * 0.5 * _side, 6.0)


# elbow and finger tips, from here
func _ends(since: float) -> PackedVector2Array:
	if since < rises:
		var up := lerpf(DEEP, -length, clampf((since - 0.1) / (rises - 0.1), 0.0, 1.0))
		return [Vector2(0.0, maxf(up, 0.0)), Vector2(0.0, up)]
	var turn := PI * 0.5 * clampf((since - rises) / falls, 0.0, 1.0)
	var low := maxf(since - rises - falls - lies, 0.0) / sinks * DEEP
	return [Vector2(0.0, low), Vector2(sin(turn) * _side, -cos(turn)) * _reach + Vector2(0.0, low + 6.0 * sin(turn))]


func _strike(since: float) -> void:
	var player := GameManager.get_player()
	if player == null or player.is_dead or since < 0.1 or HouseRows.row != 0.0:
		return
	var body := player.body_rect()
	var ends := _ends(since)
	var parts := 24
	for i in parts:
		# the last bit is fingers, they do not reach the pulpit
		if body.grow(THICK - 3.0).has_point(global_position + ends[0].lerp(ends[1], float(i) / parts)):
			player.die()
			return


func _draw() -> void:
	if _since < 0.0:
		draw_circle(Vector2(0.0, DEEP - 6.0), 9.0, Color(0.5, 0.52, 0.5))
		draw_colored_polygon([Vector2(-7, DEEP - 14), Vector2(8, DEEP - 26), Vector2(4, DEEP - 13)], Color(0.02, 0.02, 0.02))
		return
	var ends := _ends(_since)
	for i in 5:
		draw_circle(Vector2(sin(i * 9.0 + _since * 20.0) * 22.0, DEEP - 3.0), 5.0, Color(0.7, 0.8, 0.8, 0.5))
	draw_line(Vector2(0.0, DEEP), ends[0], Color(0.45, 0.5, 0.47), 16.0)
	draw_line(ends[0], ends[1], Color(0.55, 0.6, 0.56), THICK * 2.0)
	if is_lying() and (_holds or _since < rises + falls + lies - 0.5 or fmod(_since, 0.2) < 0.1):
		draw_line(Vector2.ZERO, Vector2(_reach * _side, 0.0), Color.WHITE, 2.0)
