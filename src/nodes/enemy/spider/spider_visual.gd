extends Node2D
## Draws the spider from its last two physics ticks, blended by the interpolation fraction, so planted feet stay put between ticks.

const Legs := preload("res://nodes/enemy/spider/spider_legs.gd")
const Silk := preload("res://nodes/enemy/spider/spider_thread.gd")
const HEAD := preload("res://assets/sprites/enemy/spider/spider_head.svg")
const ABDOMEN := preload("res://assets/sprites/enemy/spider/spider_abdomen.svg")
const ABDOMEN_TENSE := preload("res://assets/sprites/enemy/spider/spider_abdomen_tense.svg")
const EYE_GLOW := preload("res://assets/sprites/enemy/spider/spider_eye_glow.svg")
const HEAD_LETHAL := preload("res://assets/sprites/enemy/spider/spider_head_lethal.svg")
const ABDOMEN_LETHAL := preload("res://assets/sprites/enemy/spider/spider_abdomen_lethal.svg")
const ABDOMEN_LETHAL_TENSE := preload("res://assets/sprites/enemy/spider/spider_abdomen_lethal_tense.svg")
const EYE_GLOW_LETHAL := preload("res://assets/sprites/enemy/spider/spider_eye_glow_lethal.svg")
const FEMUR := preload("res://assets/sprites/enemy/spider/spider_femur.svg")
const TIBIA := preload("res://assets/sprites/enemy/spider/spider_tibia.svg")
const SILK_ANCHOR := preload("res://assets/sprites/enemy/spider/spider_silk_anchor.svg")
const SILK_BEAD := preload("res://assets/sprites/enemy/spider/spider_silk_bead.svg")

const HEAD_AT := Vector2(-4.5, -3.5)
const ABDOMEN_AT := Vector2(-16.0, -6.0)
const GLOW_AT := Vector2(-0.5, -4.0)
const BONE_AT := Vector2(-0.5, -1.5)
const ANCHOR_AT := Vector2(-3.5, -0.5)
const BEAD_AT := Vector2(-1.5, -1.5)
const FAR_COLOR := Color(0.5, 0.5, 0.56)
const SILK_COLOR := Color(0.91, 0.94, 1.0, 0.85)
const SILK_POINTS := 9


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
	var silk_from := PackedVector2Array()
	var silk_to := PackedVector2Array()
	var silk_mid := PackedVector2Array()
	var silk_alpha := PackedFloat32Array()

	func _init() -> void:
		hips.resize(Legs.COUNT)
		feet.resize(Legs.COUNT)
		sides.resize(Legs.COUNT)
		silk_from.resize(Silk.COUNT)
		silk_to.resize(Silk.COUNT)
		silk_mid.resize(Silk.COUNT)
		silk_alpha.resize(Silk.COUNT)


var shown := false

var _previous := Pose.new()
var _current := Pose.new()
var _fresh := true
var _lethal := false
var _silk_bead := PackedByteArray()
var _silk_blob := PackedVector2Array()
var _points := PackedVector2Array()


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	global_transform = Transform2D.IDENTITY
	_silk_bead.resize(Silk.COUNT)
	_silk_blob.resize(Silk.COUNT)
	_points.resize(SILK_POINTS)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESET_PHYSICS_INTERPOLATION:
		_fresh = true


func capture(spider: Spider) -> void:
	var swap := _previous
	_previous = _current
	_current = swap
	var pose := _current
	_lethal = spider.lethal
	pose.hub = spider._visual_hub
	pose.angle = spider._visual_angle
	pose.facing = spider._face()
	pose.tense = spider.state == Spider.State.TENSE or spider.state == Spider.State.REAR
	pose.glow = (0.85 + 0.15 * sin(spider.state_time * TAU * 8.0)) if pose.tense else 0.6
	pose.look = spider._look
	for i in Legs.COUNT:
		pose.hips[i] = spider.legs.hip[i]
		pose.feet[i] = spider.legs.foot[i]
		pose.sides[i] = spider.legs.bend(i)
	var silk = spider.silk
	for k in Silk.COUNT:
		pose.silk_from[k] = silk.from[k]
		pose.silk_to[k] = silk.to[k]
		pose.silk_mid[k] = silk.mid[k]
		pose.silk_alpha[k] = silk.alpha[k]
		_silk_bead[k] = silk.bead[k]
		_silk_blob[k] = silk.blob[k]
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
	to.silk_from = from.silk_from.duplicate()
	to.silk_to = from.silk_to.duplicate()
	to.silk_mid = from.silk_mid.duplicate()
	to.silk_alpha = from.silk_alpha.duplicate()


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
	var body := Transform2D(angle, Vector2(b.facing, 1.0), 0.0, hub)

	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	for k in Silk.COUNT:
		if b.silk_alpha[k] > 0.0:
			_strand(canvas, k, fraction)
	for i in range(4, Legs.COUNT):
		_leg(canvas, a.hips[i].lerp(b.hips[i], fraction), a.feet[i].lerp(b.feet[i], fraction), lerpf(a.sides[i], b.sides[i], fraction), FAR_COLOR)
	for i in 4:
		_leg(canvas, a.hips[i].lerp(b.hips[i], fraction), a.feet[i].lerp(b.feet[i], fraction), lerpf(a.sides[i], b.sides[i], fraction), Color.WHITE)
	canvas.draw_set_transform_matrix(body)
	var abdomen: Texture2D
	if _lethal:
		abdomen = ABDOMEN_LETHAL_TENSE if b.tense else ABDOMEN_LETHAL
	else:
		abdomen = ABDOMEN_TENSE if b.tense else ABDOMEN
	canvas.draw_texture(abdomen, ABDOMEN_AT)
	canvas.draw_texture(HEAD_LETHAL if _lethal else HEAD, HEAD_AT)
	var glow := lerpf(a.glow, b.glow, fraction)
	canvas.draw_texture(EYE_GLOW_LETHAL if _lethal else EYE_GLOW, GLOW_AT + a.look.lerp(b.look, fraction), Color(1.0, 1.0, 1.0, glow))
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


func _strand(canvas: CanvasItem, k: int, fraction: float) -> void:
	var a := _previous
	var b := _current
	var start := b.silk_from[k]
	var middle := b.silk_mid[k]
	var end := b.silk_to[k]
	if a.silk_alpha[k] > 0.0:
		start = a.silk_from[k].lerp(start, fraction)
		middle = a.silk_mid[k].lerp(middle, fraction)
		end = a.silk_to[k].lerp(end, fraction)
	var alpha := b.silk_alpha[k]
	Silk.curve(start, middle, end, _points)
	var color := SILK_COLOR
	color.a *= alpha
	canvas.draw_polyline(_points, color, -1.0)
	var tint := Color(1.0, 1.0, 1.0, alpha)
	var normal := _silk_blob[k]
	if normal != Vector2.ZERO:
		canvas.draw_set_transform(start, atan2(-normal.x, normal.y), Vector2.ONE)
		canvas.draw_texture(SILK_ANCHOR, ANCHOR_AT, tint)
		canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	if _silk_bead[k] == 1:
		canvas.draw_texture(SILK_BEAD, end + BEAD_AT, tint)


func _leg(canvas: CanvasItem, hip: Vector2, foot: Vector2, bend: float, color: Color) -> void:
	var knee := Legs.knee(hip, foot, bend)
	var lower := foot - knee
	canvas.draw_set_transform(knee, lower.angle(), Vector2(minf(lower.length() / Legs.LOWER, 1.0), 1.0))
	canvas.draw_texture(TIBIA, BONE_AT, color)
	canvas.draw_set_transform(hip, (knee - hip).angle(), Vector2(minf(hip.distance_to(knee) / Legs.UPPER, 1.0), 1.0))
	canvas.draw_texture(FEMUR, BONE_AT, color)
