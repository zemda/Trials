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
## on anything steeper it stays upright
const STEEP := 0.9
## his tail trails so far behind his back
const TRAILS := 100.0

@export var leg_scene: PackedScene

## px along its line
var front := 0.0
var length := 0.0
var speed := 0.0
## it crawls the other way since a ring cut it
var turned := false
## a ring took its tail
var is_cut := false
## how much of its head has grown
var grown := 1.0:
	set(value):
		grown = value
		_head.scale = Vector2.ONE * maxf(grown, 0.01)
## px to the head of a half that comes back towards it
var room_ahead := INF

var _route: WormLine
var _legs: Array[WormLeg] = []
var _stride := -1
## the straight leg of the line its head was drawn on and where that was then
var _laid_on := -1
var _laid_at := Vector2.ZERO

@onready var fsm: FSM = $FSM
@onready var _body: WormBody = $Body
@onready var _picture: Node2D = $Picture
@onready var _head: Node2D = $Picture/Head
@onready var _shine: Line2D = $Picture/Shine
@onready var _skull: Sprite2D = $Picture/Head/Skull
@onready var _eye: Node2D = $Picture/Head/Eye
@onready var _bite: CollisionShape2D = $Picture/Head/HazardArea/Shape


func _ready() -> void:
	fsm.set_host(self)


func lay(route: WormLine, at: float, long: float, pace: float) -> void:
	_route = route
	front = at
	length = long
	speed = pace
	room_ahead = INF
	var count := route.bare.size()
	while _legs.size() < count:
		var leg: WormLeg = leg_scene.instantiate()
		add_child(leg)
		_legs.append(leg)
	for i in count:
		var span := route.bare[i]
		_legs[i].lay(route.point_at(span.x), route.point_at(span.y), span.x)
	for i in range(count, _legs.size()):
		_legs[i].lay(Vector2.ZERO, Vector2.ZERO, 0.0)
	_body.lay(route, front, length)
	show()
	place(Vector2.ZERO)
	reset_physics_interpolation()


func glimmers(on: bool) -> void:
	_eye.visible = on


func back() -> float:
	return front - length


func is_on(route: WormLine) -> bool:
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
	if back() >= _route.total + TRAILS or pace < 0.0 and front < 0.0:
		leave()


func carry(pace: float) -> void:
	for leg in _legs:
		leg.carry(pace)


func place(shake: Vector2) -> void:
	var neck := front - HEAD * floorf(grown)
	for leg in _legs:
		leg.cover(back(), neck)
	_body.follow(front, length, grown, is_cut, shake)
	var leg := _route.leg_of(front - HEAD, front + SHINES)
	if leg < 0 or leg != _laid_on:
		_draw_head()
		_laid_on = leg
		_laid_at = _route.point_at(front)
		_picture.position = Vector2.ZERO
	else:
		_picture.position = _route.point_at(front) - _laid_at
	var stride := floori(front / STRIDE)
	if stride != _stride:
		_stride = stride
		_skull.frame = posmod(stride / 2, STEPS)


func _draw_head() -> void:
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


## along the slope and still upright, like the band that carries him. A mirrored piece turns the other way
func _lean(piece: Node2D, way: Vector2) -> void:
	var slope := Vector2(absf(way.x), way.y).angle() * signf(piece.scale.x)
	piece.rotation = slope if absf(slope) < STEEP else 0.0
	piece.skew = -piece.rotation
