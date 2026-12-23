class_name WetTongue
extends Tongue
## a tongue with a painted skin that slides up into the mouth, lips part for him and shut on him

signal shivered
signal chewed

const GLOW := 6.0
const ROUNDED: Array[float] = [0.94, 0.8, 0.5]
const END_STEP := 2.5
const PARTED := 4.0
const PARTS_FROM := 70.0
const SHUT := 3.0
const SHUTS := 0.06
const LETS_GO := 0.5

## the skin ends this far above the end, the tip takes the rest
@export_range(0.0, 48.0, 1.0, "suffix:px") var tip_length := 0.0
@export var lip_left: Node2D
@export var lip_right: Node2D

var _shut := 0.0
var _chew: Tween

@onready var _skin: Line2D = $Skin
@onready var _tip: Sprite2D = $Tip


func _ready() -> void:
	super()
	if lip_left != null:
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
	var line := _hanging(SHIVER * signf(sin(_held * 90.0)) if is_held() and _held <= delay else 0.0)
	if line.size() < 2:
		return
	if _reach_glow > 0.0:
		_draw_reach(_evened(_hanging(0.0)))
	_tip.position = line[-1]
	_tip.rotation = (line[-1] - line[-2]).angle() - PI * 0.5
	# from the tip up, so the skin goes with it when it is reeled in
	line.reverse()
	_skin.points = line
	if lip_left == null:
		return
	var parted := PARTED * clampf(1.0 - (_shown - bite) / PARTS_FROM, 0.0, 1.0) if is_held() else 0.0
	lip_left.position.x = _shut - parted
	lip_right.position.x = parted - _shut


func _draw_reach(line: PackedVector2Array) -> void:
	var tint := Color(REACH_GLOW, 0.7 * _reach_glow)
	var wide := _skin.width + GLOW
	var way := (line[-1] - line[-2]).normalized()
	line.append(line[-1] + way * maxf(tip_length * 0.6, 1.0))
	draw_polyline(line, tint, wide, true)
	var end := line[-1]
	for part in ROUNDED:
		draw_line(end, end + way * END_STEP, tint, wide * part)
		end += way * END_STEP


func _evened(line: PackedVector2Array) -> PackedVector2Array:
	var even := line.duplicate()
	for i in range(1, line.size() - 1):
		even[i] = (line[i - 1] + line[i] * 2.0 + line[i + 1]) * 0.25
	return even


func _hanging(shiver: float) -> PackedVector2Array:
	var points := _shown_points()
	var line := PackedVector2Array()
	var left := maxf(_shown - tip_length, 1.0)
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
