class_name BreathHairs
extends Node2D
## tufts on the walls of a breath, all of them lean the way the next one will go

const LENGTH := 14.0
const STRANDS := 5
const SPREAD := 4.0
const LEAN := 0.95
const SWING_TIME := 0.35
const HAIR := Color(0.85, 0.85, 0.88)

var _zone: BreathZone
var _lean := 1.0
var _swing: Tween


func _init(zone: BreathZone) -> void:
	_zone = zone


func _ready() -> void:
	_lean = _zone.next
	_zone.turned.connect(_turn)


func _turn(next: float) -> void:
	if _swing != null:
		_swing.kill()
	_swing = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_swing.tween_method(_bend, _lean, next, SWING_TIME).set_trans(Tween.TRANS_SINE)


func _bend(lean: float) -> void:
	_lean = lean
	queue_redraw()


func _draw() -> void:
	var across := _zone.dir.orthogonal()
	for root in _zone.hairs:
		# out of whichever wall it stands on, towards the middle
		var out := across * (-signf(root.dot(across)) if root.dot(across) != 0.0 else 1.0)
		var tip := (out * cos(LEAN * _lean) + _zone.dir * sin(LEAN * _lean)) * LENGTH
		for strand in STRANDS:
			var foot := root + _zone.dir * SPREAD * (strand - (STRANDS - 1) * 0.5)
			draw_line(foot, foot + tip * (1.0 - 0.12 * (strand % 2)), HAIR, 1.0)
