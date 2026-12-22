class_name Worm
extends Node2D
## one worm or what is left of one, it crawls along its line until it is off it

const HEIGHT := 48.0
const HEAD := 48.0
const PLATE := 16.0
## the line shines so far before a head
const SHINES := 20.0 * PLATE
const SHINE_POINTS := 7
## from here on it backs away from a half that comes towards it
const SHIES := 8.0 * PLATE
## px along its line from one picture of its steps to the next
const STRIDE := 6.0
const STEPS := 4
## on anything steeper its plates stay upright
const STEEP := 0.9

@export var leg_scene: PackedScene
@export var plate_scene: PackedScene

## px along its line
var front := 0.0
var length := 0.0:
	set(value):
		length = value
		_laid_on = null
var speed := 0.0
## it crawls the other way since a ring cut it
var turned := false
## how much of its head has grown
var grown := 1.0:
	set(value):
		grown = value
		_head.scale = Vector2.ONE * maxf(grown, 0.01)
## px to the head of a half that comes back towards it
var room_ahead := INF

var _route: RoutePath
var _legs: Array[WormLeg] = []
var _plates: Array[Sprite2D] = []
var _stride := -1
## the straight leg it was drawn on and where its tail was then
var _laid_on: WormLeg
var _laid_at := Vector2.ZERO

@onready var fsm: FSM = $FSM
@onready var _picture: Node2D = $Picture
@onready var _body: Node2D = $Picture/Plates
@onready var _head: Node2D = $Picture/Head
@onready var _shine: Line2D = $Picture/Shine
@onready var _skull: Sprite2D = $Picture/Head/Skull
@onready var _eye: Node2D = $Picture/Head/Eye
@onready var _bite: CollisionShape2D = $Picture/Head/HazardArea/Shape


func _ready() -> void:
	fsm.set_host(self)


func lay(route: RoutePath, at: float, long: float, pace: float) -> void:
	_route = route
	front = at
	length = long
	speed = pace
	room_ahead = INF
	var count := route.corners.size() - 1
	while _legs.size() < count:
		var leg: WormLeg = leg_scene.instantiate()
		add_child(leg)
		_legs.append(leg)
	var start := 0.0
	for i in count:
		_legs[i].lay(route.corners[i], route.corners[i + 1], start)
		start += route.corners[i].distance_to(route.corners[i + 1])
	for i in range(count, _legs.size()):
		_legs[i].lay(Vector2.ZERO, Vector2.ZERO, 0.0)
	var plates := roundi(length / PLATE)
	while _plates.size() < plates:
		var plate: Sprite2D = plate_scene.instantiate()
		_body.add_child(plate)
		_plates.append(plate)
	show()
	place(Vector2.ZERO)
	reset_physics_interpolation()


func glimmers(on: bool) -> void:
	_eye.visible = on


func back() -> float:
	return front - length


func is_on(route: RoutePath) -> bool:
	return _route == route


func is_gone() -> bool:
	return not visible


func leave() -> void:
	hide()
	_bite.disabled = true
	for leg in _legs:
		leg.cover(0.0, 0.0)


func step(delta: float) -> void:
	fsm.step(delta)


func crawl(pace: float, delta: float) -> void:
	carry(pace)
	front += pace * delta
	place(Vector2.ZERO)
	if back() >= _route.total or pace < 0.0 and front < 0.0:
		leave()


func carry(pace: float) -> void:
	for leg in _legs:
		leg.carry(pace)


func place(shake: Vector2) -> void:
	var neck := front - HEAD * floorf(grown)
	for leg in _legs:
		leg.cover(back(), neck)
	var leg := _leg_under(back(), front + SHINES)
	if leg == null or leg != _laid_on or shake != Vector2.ZERO:
		_draw_anew(neck, shake)
		_laid_on = leg if shake == Vector2.ZERO else null
		_laid_at = _route.point_at(back())
		_picture.position = Vector2.ZERO
	else:
		_picture.position = _route.point_at(back()) - _laid_at
	var stride := floori(front / STRIDE)
	if stride != _stride:
		_stride = stride
		for i in _plates.size():
			_plates[i].frame = posmod(stride + i, STEPS)
		_skull.frame = posmod(stride / 2, STEPS)


func _leg_under(from: float, to: float) -> WormLeg:
	for leg in _legs:
		if leg.spans(from, to):
			return leg
	return null


func _draw_anew(neck: float, shake: Vector2) -> void:
	var joint := _route.point_at(back())
	for i in _plates.size():
		var at := back() + (i + 0.5) * PLATE
		var next := _route.point_at(at + PLATE * 0.5)
		var plate := _plates[i]
		plate.visible = at < neck and at > 0.0 and at < _route.total
		plate.position = (joint + next) * 0.5 + (shake if i % 2 == 0 else -shake)
		plate.scale.x = -1.0 if next.x < joint.x else 1.0
		_lean(plate, next - joint)
		joint = next
	var brow := front - HEAD * 0.5
	_head.visible = front > 0.0 and brow < _route.total
	_bite.disabled = grown < 1.0 or not _head.visible
	_head.position = _route.point_at(brow)
	var way := _route.point_at(front) - _head.position
	if way.x != 0.0:
		_head.scale.x = absf(_head.scale.x) * signf(way.x)
	_lean(_skull, way)
	_lean(_eye, way)
	for i in SHINE_POINTS:
		_shine.set_point_position(i, _route.point_at(clampf(front + SHINES * i / (SHINE_POINTS - 1), 0.0, _route.total)))


## along the slope and still upright, like the band that carries him
func _lean(piece: Node2D, way: Vector2) -> void:
	var slope := Vector2(absf(way.x), way.y).angle()
	piece.rotation = slope if absf(slope) < STEEP else 0.0
	piece.skew = -piece.rotation
