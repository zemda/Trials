class_name ClothThief
extends DepthPlane
## Far behind, one of her legs comes down, takes a cloth off the line and is gone with it. It hurts nobody.

## seconds after he is there: it comes, it holds the cloth, it goes, it is gone
const COMES := 0.5
const HOLDS := 2.6
const GOES := 3.3
const GONE := 7.0
## px of line to each side
const LINE := 1100.0
const SAG := 9.0
## px of him from the middle of the stage at which the line fades and is gone
const FADES := Vector2(300.0, 500.0)

## where he has to be, px from here
@export var stage := Rect2(-512.0, -320.0, 512.0, 344.0)
## where she stands, and where the tip waits, px from the line
@export var stands := Vector2(150.0, -900.0)
@export var waits := Vector2(60.0, -640.0)
@export var line_color := Color(0.42, 0.38, 0.4)

var _place := Vector2.ZERO
var _time := 0.0
var _sag := RigSpring.new(2.2, 0.16)
var _swing := RigSpring.new(0.7, 0.3)
var _gather := RigSpring.new(1.1, 0.7)

@onready var _leg: WeaverLeg = $Leg
@onready var _cloth: Sprite2D = $Cloth


func _ready() -> void:
	_place = global_position
	hang(Transform2D(0.0, _place))
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	reset()
	super()


func reset() -> void:
	_time = 0.0
	_sag.snap(SAG)
	_swing.snap(0.0)
	_gather.snap(1.0)
	_leg.put(_in_leg(waits))
	_leg.settle(_in_leg(stands))
	_leg.hide()
	_cloth.show()
	_hold(Vector2.ZERO)
	queue_redraw()


func _physics_process(delta: float) -> void:
	var him := GameManager.get_player().global_position - _place
	modulate.a = 1.0 - smoothstep(FADES.x, FADES.y, absf(him.x - stage.get_center().x))
	if _time == 0.0 and not stage.has_point(him):
		return
	var before := _time
	_time = minf(_time + delta, GONE)
	if before == GONE:
		return
	if before < COMES and _time >= COMES:
		_leg.show()
		_leg.reach(Vector2.ZERO, 0.4, 1.0)
	if before < GOES and _time >= GOES:
		_leg.reach(_in_leg(waits), 0.26, 1.0)
	_leg.tick(_in_leg(stands), 0.0, delta)
	var held := _time >= HOLDS
	_sag.step(0.0 if _time >= GOES else SAG, delta)
	_gather.step(0.45 if held else 1.0, delta)
	if _time >= GOES:
		var tip := _leg.foot * _leg.scale
		_swing.step(clampf((_cloth.position.x - tip.x) * 0.12, -0.5, 0.5), delta)
		_hold(tip)
	else:
		_hold(Vector2(0.0, _sag.value - SAG))
	queue_redraw()
	if _time == GONE:
		_leg.hide()
		_cloth.hide()


func _hold(at: Vector2) -> void:
	_cloth.position = at
	_cloth.rotation = _swing.value
	_cloth.scale.x = _gather.value


func _in_leg(at: Vector2) -> Vector2:
	return at / _leg.scale


func _draw() -> void:
	var points := PackedVector2Array()
	for i in 41:
		var x := (i / 20.0 - 1.0) * LINE
		points.append(Vector2(x, (_sag.value - SAG) * exp(-absf(x) / 260.0)))
	draw_polyline(points, line_color, 2.0)
