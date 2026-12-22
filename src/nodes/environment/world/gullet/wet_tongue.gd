class_name WetTongue
extends Tongue
## a tongue with a painted skin, the lips it comes out of part for him and shut on him

signal shivered
signal chewed

const GLOW_WIDTH := 17.0
const PARTED := 4.0
const PARTS_FROM := 70.0
const SHUT := 3.0
const SHUTS := 0.06
const LETS_GO := 0.5

var _shut := 0.0
var _chew: Tween

@onready var _skin: Line2D = $Skin
@onready var _tip: Sprite2D = $Tip
@onready var _left: Node2D = $LipLeft
@onready var _right: Node2D = $LipRight


func _ready() -> void:
	super()
	bit.connect(_close)
	chewed.connect(_close)


func grab(player: Player) -> void:
	super(player)
	shivered.emit()


func swing(input_axis: float, climb_axis: float, delta: float) -> Vector2:
	var velocity := super(input_axis, climb_axis, delta)
	if toothless and not is_held():
		chewed.emit()
	return velocity


func _close() -> void:
	if _chew != null:
		_chew.kill()
	_chew = create_tween()
	_chew.tween_method(_press, 0.0, SHUT, SHUTS)
	_chew.tween_method(_press, SHUT, 0.0, LETS_GO).set_trans(Tween.TRANS_BOUNCE)


func _press(amount: float) -> void:
	_shut = amount
	queue_redraw()


func _draw() -> void:
	var line := _hanging()
	if line.size() < 2:
		return
	if _reach_glow > 0.0:
		draw_polyline(line, Color(REACH_GLOW, 0.7 * _reach_glow), GLOW_WIDTH)
	_tip.position = line[-1]
	_tip.rotation = (line[-1] - line[-2]).angle() - PI * 0.5
	# from the tip up, so the skin goes with it when it is reeled in
	line.reverse()
	_skin.points = line
	var parted := PARTED * clampf(1.0 - (_shown - bite) / PARTS_FROM, 0.0, 1.0) if is_held() else 0.0
	_left.position.x = _shut - parted
	_right.position.x = parted - _shut


func _hanging() -> PackedVector2Array:
	var points := _shown_points()
	var line := PackedVector2Array()
	var left := _shown
	var shiver := SHIVER * signf(sin(_held * 90.0)) if is_held() and _held <= delay else 0.0
	for i in points.size():
		var at := to_local(points[i])
		if i > 0:
			var step := at - line[i - 1]
			if step.length() > left:
				line.append(line[i - 1] + step.normalized() * left)
				break
			left -= step.length()
		line.append(at + Vector2(shiver if i % 4 == 2 else 0.0, 0.0))
	return line
