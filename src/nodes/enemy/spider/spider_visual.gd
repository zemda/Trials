extends Node2D
## Draws the spider from its last two physics ticks, blended by the interpolation fraction, so planted feet stay put between ticks.

const Legs := preload("res://nodes/enemy/spider/spider_legs.gd")
const HEAD := preload("res://assets/sprites/enemy/spider/spider_head.svg")
const ABDOMEN := preload("res://assets/sprites/enemy/spider/spider_abdomen.svg")
const ABDOMEN_TENSE := preload("res://assets/sprites/enemy/spider/spider_abdomen_tense.svg")
const FEMUR := preload("res://assets/sprites/enemy/spider/spider_femur.svg")
const TIBIA := preload("res://assets/sprites/enemy/spider/spider_tibia.svg")
const EYE_GLOW := preload("res://assets/sprites/enemy/spider/spider_eye_glow.svg")

const HEAD_AT := Vector2(-4.5, -3.5)
const ABDOMEN_AT := Vector2(-16.0, -6.0)
const GLOW_AT := Vector2(-0.5, -4.0)
const BONE_AT := Vector2(-0.5, -1.5)
const FAR_COLOR := Color(0.5, 0.5, 0.56)
const THREAD_COLOR := Color(1.0, 1.0, 1.0, 0.8)


class Pose:
	var hub := Vector2.ZERO
	var angle := 0.0
	var facing := 1.0
	var tense := false
	var glow := 0.0
	var look := Vector2.ZERO
	var hips := PackedVector2Array()
	var feet := PackedVector2Array()
	var sides := PackedFloat32Array()
	var thread := false
	var anchor := Vector2.ZERO
	var spinneret := Vector2.ZERO

	func _init() -> void:
		hips.resize(Legs.COUNT)
		feet.resize(Legs.COUNT)
		sides.resize(Legs.COUNT)


var shown := false

var _previous := Pose.new()
var _current := Pose.new()
var _fresh := true


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	global_transform = Transform2D.IDENTITY


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESET_PHYSICS_INTERPOLATION:
		_fresh = true


func capture(spider: Spider) -> void:
	var swap := _previous
	_previous = _current
	_current = swap
	var pose := _current
	pose.hub = spider._visual_hub
	pose.angle = spider._visual_angle
	pose.facing = spider.facing
	pose.tense = spider.state == Spider.State.TENSE
	pose.glow = 1.0 if pose.tense else 0.6
	pose.look = spider._look
	for i in Legs.COUNT:
		pose.hips[i] = spider.legs.hip[i]
		pose.feet[i] = spider.legs.foot[i]
		pose.sides[i] = spider.legs.bend(i)
	pose.thread = spider.on_thread
	pose.anchor = spider.thread_anchor_point
	pose.spinneret = spider.spinneret()
	if _fresh:
		_copy(_current, _previous)
		_fresh = false
	shown = true


func _copy(from: Pose, to: Pose) -> void:
	to.hub = from.hub
	to.angle = from.angle
	to.facing = from.facing
	to.tense = from.tense
	to.glow = from.glow
	to.look = from.look
	to.hips = from.hips.duplicate()
	to.feet = from.feet.duplicate()
	to.sides = from.sides.duplicate()
	to.thread = from.thread
	to.anchor = from.anchor
	to.spinneret = from.spinneret


func _process(_delta: float) -> void:
	if shown:
		queue_redraw()


func _draw() -> void:
	if not shown:
		return
	var fraction := Engine.get_physics_interpolation_fraction() if get_tree().physics_interpolation else 1.0
	paint(self, fraction)


func paint(canvas: CanvasItem, fraction: float) -> void:
	var a := _previous
	var b := _current
	var hub := a.hub.lerp(b.hub, fraction)
	var angle := lerp_angle(a.angle, b.angle, fraction)
	var facing := lerpf(a.facing, b.facing, fraction)
	var body := Transform2D(angle, Vector2(facing, 1.0), 0.0, hub)

	if b.thread:
		canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
		var anchor := a.anchor.lerp(b.anchor, fraction) if a.thread else b.anchor
		canvas.draw_line(anchor, a.spinneret.lerp(b.spinneret, fraction), THREAD_COLOR, 1.0)
	for i in range(4, Legs.COUNT):
		_leg(canvas, a.hips[i].lerp(b.hips[i], fraction), a.feet[i].lerp(b.feet[i], fraction), lerpf(a.sides[i], b.sides[i], fraction), FAR_COLOR)
	for i in 4:
		_leg(canvas, a.hips[i].lerp(b.hips[i], fraction), a.feet[i].lerp(b.feet[i], fraction), lerpf(a.sides[i], b.sides[i], fraction), Color.WHITE)
	canvas.draw_set_transform_matrix(body)
	canvas.draw_texture(ABDOMEN_TENSE if b.tense else ABDOMEN, ABDOMEN_AT)
	canvas.draw_texture(HEAD, HEAD_AT)
	var glow := lerpf(a.glow, b.glow, fraction)
	canvas.draw_texture(EYE_GLOW, GLOW_AT + a.look.lerp(b.look, fraction), Color(1.0, 1.0, 1.0, glow))
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


func _leg(canvas: CanvasItem, hip: Vector2, foot: Vector2, bend: float, color: Color) -> void:
	var knee := Legs.knee(hip, foot, bend)
	var lower := foot - knee
	canvas.draw_set_transform(knee, lower.angle(), Vector2(minf(lower.length() / Legs.LOWER, 1.0), 1.0))
	canvas.draw_texture(TIBIA, BONE_AT, color)
	canvas.draw_set_transform(hip, (knee - hip).angle(), Vector2(minf(hip.distance_to(knee) / Legs.UPPER, 1.0), 1.0))
	canvas.draw_texture(FEMUR, BONE_AT, color)
