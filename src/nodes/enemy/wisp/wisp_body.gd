class_name WispBody
extends RefCounted

enum Weight { SIZE, SKIRT, TURN, OFF, WATER, FACE }
enum Part { ARMS, SKIRT = 25, BELL, WATER, BUBBLE, EYE, STING = 31 }

const FINE := 3.0
const WATERS := 32
const HANGS := 1.0
const SKIRT := 5.4
const TOP := 7.0
const WIDE := 9.0
const LEVEL := Vector2(6.6, -1.4)
const EYES := Vector2(2.6, 2.8)
const LOWEST := 3.0
const BOTTOM := 5.0

var middle := Vector2.ZERO
var crown := Vector2.UP
var rim := Transform2D.IDENTITY

var sting := 0.0
var awake := 1.0
var bubble := 1.0

var _figure: CreatureFigure
var _bell := Transform2D.IDENTITY
var _drops := -1


func _init(figure: CreatureFigure) -> void:
	_figure = figure


func take(place: Vector2, at: PackedVector2Array) -> void:
	var turn := at[Weight.TURN].x
	var size := at[Weight.SIZE]
	middle = place + at[Weight.OFF]
	crown = Vector2.UP.rotated(turn)
	_bell = Transform2D(turn, size / FINE, 0.0, middle)
	rim = Transform2D(turn, at[Weight.SKIRT], 0.0, middle - crown * (HANGS * size.y))
	rim.origin -= crown * (SKIRT * at[Weight.SKIRT].y)


func keep_in(room: WispRoom) -> void:
	var one := rim * Vector2(-WIDE, 0.0)
	var other := rim * Vector2(WIDE, 0.0)
	var by := (room.low - one.min(other)).max(Vector2.ZERO) + (room.high - one.max(other)).min(Vector2.ZERO)
	middle += by
	rim.origin += by
	_bell.origin += by


func lay(at: PackedVector2Array, arms: PackedVector2Array, drops: int) -> void:
	for arm in WispArms.ARMS:
		var i := arm * (WispArms.LINKS + 1)
		for link in WispArms.LINKS:
			_figure.span(Part.ARMS + arm * WispArms.LINKS + link, arms[i + link], arms[i + link + 1], WispArms.LONG[arm])
	var turn := at[Weight.TURN].x
	_figure.lay(Part.SKIRT, Transform2D(turn, at[Weight.SKIRT] / FINE, 0.0, rim.origin + crown * (SKIRT * at[Weight.SKIRT].y)))
	_figure.lay(Part.BELL, _bell)
	if drops != _drops:
		_drops = drops
		_figure.wear(Part.WATER, WATERS + drops)
	var pull := Vector2.DOWN.rotated(at[Weight.WATER].x)
	_figure.lay(Part.WATER, _bell * Transform2D((pull.rotated(-turn) * at[Weight.SIZE]).angle() - PI * 0.5, Vector2.ZERO))
	var level := lerpf(LEVEL.x, LEVEL.y, float(drops) / WispDrops.COUNT)
	var side := pull.orthogonal() * (1.4 * sin(bubble * 11.0))
	_figure.show_part(Part.BUBBLE, bubble < 1.0)
	_figure.lay(Part.BUBBLE, _bell * Transform2D(0.0, (pull * lerpf(BOTTOM, minf(level + 1.0, BOTTOM), bubble) + side).rotated(-turn) * FINE))
	var face := at[Weight.FACE] + pull * minf(level + EYES.y, LOWEST)
	var straight := snappedf(at[Weight.WATER].x, PI * 0.5)
	var half := Vector2(0.0, 0.5) if absf(sin(straight)) < 0.5 else Vector2(0.5, 0.0)
	var size := at[Weight.SIZE]
	if absf(cos(straight - turn)) < 0.7:
		size = Vector2(size.y, size.x)
	for i in 2:
		var eye := face + pull.orthogonal() * (EYES.x * (i * 2 - 1))
		_figure.place(Part.EYE + i, (_bell * (eye.rotated(-turn) * FINE) - half).round() + half, straight, size * Vector2(1.0, awake) / FINE)
	_figure.show_part(Part.STING, sting > 0.0)
	_figure.place(Part.STING, middle + crown * (TOP * at[Weight.SIZE].y - 2.0 * sting), turn, Vector2.ONE * (sting / FINE))
