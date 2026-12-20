class_name SpiderVisual
extends Node2D
## Draws the spider from its last two physics ticks, blended by the interpolation fraction, so planted feet stay put between ticks.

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
	var silk_bead := PackedByteArray()
	var silk_blob := PackedVector2Array()

	func _init() -> void:
		hips.resize(SpiderLegs.COUNT)
		feet.resize(SpiderLegs.COUNT)
		sides.resize(SpiderLegs.COUNT)
		silk_from.resize(SpiderSilk.COUNT)
		silk_to.resize(SpiderSilk.COUNT)
		silk_mid.resize(SpiderSilk.COUNT)
		silk_alpha.resize(SpiderSilk.COUNT)
		silk_bead.resize(SpiderSilk.COUNT)
		silk_blob.resize(SpiderSilk.COUNT)

	func capture(spider: Spider) -> void:
		var body := spider.body
		hub = body.hub
		angle = body.angle
		facing = body.face()
		tense = spider.bracing()
		glow = (0.85 + 0.15 * sin(spider.state_time * TAU * 8.0)) if tense else 0.6
		look = body.look
		var legs := spider.legs
		for i in SpiderLegs.COUNT:
			hips[i] = legs.hip[i]
			feet[i] = legs.foot[i]
			sides[i] = legs.bend(i)
		var silk := spider.silk
		for k in SpiderSilk.COUNT:
			silk_from[k] = silk.from[k]
			silk_to[k] = silk.to[k]
			silk_mid[k] = silk.mid[k]
			silk_alpha[k] = silk.alpha[k]
			silk_bead[k] = silk.bead[k]
			silk_blob[k] = silk.blob[k]


var shown := false

var _previous := Pose.new()
var _current := Pose.new()
var _fresh := true
var _lethal := false
var _points := PackedVector2Array()


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	global_transform = Transform2D.IDENTITY
	_points.resize(SILK_POINTS)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESET_PHYSICS_INTERPOLATION:
		_fresh = true


func capture(spider: Spider) -> void:
	var swap := _previous
	_previous = _current
	_current = swap
	_lethal = spider.lethal
	_current.capture(spider)
	if _fresh:
		_copy(_current, _previous)
		_fresh = false
	shown = true


func replay(pose: Pose, lethal: bool) -> void:
	_lethal = lethal
	_current = pose
	_copy(pose, _previous)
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
	to.silk_bead = from.silk_bead.duplicate()
	to.silk_blob = from.silk_blob.duplicate()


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
	for k in SpiderSilk.COUNT:
		if b.silk_alpha[k] > 0.0:
			_strand(canvas, k, fraction)
	for i in range(4, SpiderLegs.COUNT):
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
	SpiderSilk.curve(start, middle, end, _points)
	var color := SILK_COLOR
	color.a *= alpha
	canvas.draw_polyline(_points, color, -1.0)
	var tint := Color(1.0, 1.0, 1.0, alpha)
	var normal := b.silk_blob[k]
	if normal != Vector2.ZERO:
		canvas.draw_set_transform(start, atan2(-normal.x, normal.y), Vector2.ONE)
		canvas.draw_texture(SILK_ANCHOR, ANCHOR_AT, tint)
		canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
	if b.silk_bead[k] == 1:
		canvas.draw_texture(SILK_BEAD, end + BEAD_AT, tint)


func _leg(canvas: CanvasItem, hip: Vector2, foot: Vector2, bend: float, color: Color) -> void:
	var knee := SpiderLegs.knee(hip, foot, bend)
	var lower := foot - knee
	canvas.draw_set_transform(knee, lower.angle(), Vector2(minf(lower.length() / SpiderLegs.LOWER, 1.0), 1.0))
	canvas.draw_texture(TIBIA, BONE_AT, color)
	canvas.draw_set_transform(hip, (knee - hip).angle(), Vector2(minf(hip.distance_to(knee) / SpiderLegs.UPPER, 1.0), 1.0))
	canvas.draw_texture(FEMUR, BONE_AT, color)
