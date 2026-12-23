class_name LoomSpool
extends Node2D
## A spool loose in the loom: it rolls over floor and flat threads, falls past ladders and knocks him over or kills.

## where it went to pieces
signal broke(at: Vector2)

## px, how far under its path it stays on the ground
const STICK := 8.0
## px/s down that one hears when it lands
const HARD := 60.0
## px a knot may lie beside its path
const KNOT := 14.0
## share of its hop at the far end of a thread
const LOW_HOP := 0.25
const REST_TIME := 0.35
## share of its radius, who is nearer lies under it
const OVER := 0.6

@export var radius := 24.0
## px/s it rolls at
@export var speed := 144.0
@export var pickup := 300.0
@export var gravity := 900.0
@export var top_fall := 420.0
@export var deadly := false
## kills whom it rolls over or meets at a wall
@export var crushes := false
## px/s it knocks him with
@export var blow := 260.0
## whose threads have knots for it, and bear it while he still flies
@export var thread: ThreadSpool
## share of its speed a knot takes, and px/s it hops where the thread begins over a gap
@export_range(0.0, 1.0) var bump := 0.0
@export var hop := 180.0
## px a thread gives under it
@export var sags := 0.0
## a drop onto level ground stops it
@export var thuds := true
## gone when a wall stops it, else it stays lying
@export var breaks := false
@export var lands_with := &"thud"
## how it looks once a wall has stopped it: half a step back, out of his way
@export var rest_tone := Color.WHITE
@export var rest_shift := Vector2.ZERO
@export_range(0.5, 1.0) var rest_size := 1.0
## px below where it set off before it is gone
@export var lost := 640.0
@export_flags_2d_physics var ground := 1089
@export_flags_2d_physics var walls := 1

var velocity := Vector2.ZERO

var _way := 0.0
var _grounded := false
var _brittle := false
var _rest: Tween
var _from := 0.0
var _left_ground := 0.0
var _touching := false
var _ray := PhysicsRayQueryParameters2D.new()
var _hit: Dictionary

@onready var _cue: SoundCue = $Cue
@onready var _look: Node2D = $Wheel
@onready var _rolls := get_node_or_null(^"Rolls") as SoundLoop


func _init() -> void:
	add_to_group(SwitchPlate.STONES)
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	var rolls := velocity.x != 0.0
	velocity.y = minf(velocity.y + gravity * delta, top_fall)
	if _grounded and not _brittle and velocity.x * _way < speed:
		velocity.x = move_toward(velocity.x, _way * speed, pickup * delta)
	var next := global_position + velocity * delta
	if velocity.x != 0.0 and _cast(global_position, next + Vector2(signf(velocity.x) * radius, -velocity.y * delta), walls):
		if breaks:
			put_away()
			return
		next.x = global_position.x
		velocity.x = 0.0
		_way = 0.0
		_step_back()
	if velocity.y >= 0.0 and _cast(Vector2(next.x, global_position.y), next + Vector2(0.0, radius + (STICK if _grounded else 0.0)), ground):
		next.y = (_hit.position as Vector2).y - radius
		_land(next.y, _hit.normal)
	else:
		if _grounded:
			_left_ground = global_position.y
		_grounded = false
		var borne := _loose_height(next) - radius if thread != null and velocity.y > 0.0 else INF
		if borne < next.y:
			next.y = borne
			thread.newest().press(next, radius)
	if not visible:
		return
	if thread != null and bump > 0.0 and not _brittle:
		_meet_knots(next)
	if sags > 0.0 and _grounded:
		for line in thread.lines():
			line.weigh(next + Vector2(0.0, radius), sags)
	global_position = next
	if _rolls != null:
		_rolls.turn(_grounded)
	rotation = wrapf(rotation + velocity.x * delta / radius, -PI, PI)
	_strike(rolls)
	if next.y > _from + lost:
		put_away()


func lie(at: Vector2) -> void:
	global_position = at
	rotation = 0.0
	velocity = Vector2.ZERO
	_step_out()
	show()
	set_physics_process(false)
	reset_physics_interpolation()


## a brittle one falls off the ledge and breaks
func launch(at: Vector2, push: Vector2, way: float, brittle := false) -> void:
	lie(at)
	_brittle = brittle
	velocity = push
	_way = way
	_grounded = false
	_touching = false
	_from = at.y
	_left_ground = at.y
	set_physics_process(true)


func put_away() -> void:
	hide()
	set_physics_process(false)
	if _rolls != null:
		_rolls.turn(false)


## what a plate feels of it
func press_rect() -> Rect2:
	if not visible:
		return Rect2()
	return Rect2(global_position + Vector2(-radius, radius - 4.0), Vector2(radius * 2.0, 6.0))


func _land(height: float, normal: Vector2) -> void:
	if not _grounded and velocity.y > HARD:
		_cue.say(lands_with, clampf(velocity.y / top_fall * 1.4, 0.3, 1.0))
	if _brittle and not _grounded and height - _from > radius * 2.0:
		broke.emit(global_position)
		put_away()
		return
	if absf(normal.x) > 0.05:
		_way = signf(normal.x)
	elif thuds and not _grounded and height - _left_ground > 32.0:
		velocity.x = 0.0
		_way = 0.0
	velocity.y = 0.0
	_grounded = true


func _step_back() -> void:
	if rest_size == 1.0 and rest_shift == Vector2.ZERO and rest_tone == Color.WHITE:
		return
	_step_out()
	_rest = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_rest.tween_property(_look, ^"scale", Vector2.ONE * rest_size, REST_TIME)
	_rest.tween_property(_look, ^"position", rest_shift, REST_TIME)
	_rest.tween_property(_look, ^"modulate", rest_tone, REST_TIME)


func _step_out() -> void:
	if _rest != null:
		_rest.kill()
	_look.scale = Vector2.ONE
	_look.position = Vector2.ZERO
	_look.modulate = Color.WHITE


func _meet_knots(next: Vector2) -> void:
	for line in thread.lines():
		_meet_knot(line.left, line.right, next)
		_meet_knot(line.right, line.left, next)
	var loose := thread.newest()
	if loose != null and loose.way == ThreadLine.Way.LOOSE:
		_meet_knot(loose.left, loose.right, next)


func _meet_knot(knot: Vector2, other: Vector2, next: Vector2) -> void:
	if (knot.x - global_position.x) * (knot.x - next.x) > 0.0 or knot.x == global_position.x or absf(global_position.y + radius - knot.y) > KNOT:
		return
	velocity.x *= 1.0 - bump
	var ahead := knot + Vector2(_way * radius, -KNOT)
	var leaps := (other.x - knot.x) * _way > 0.0 and not _cast(ahead, ahead + Vector2(0.0, KNOT + radius * 2.0), walls)
	velocity.y = -hop * (1.0 if leaps else LOW_HOP)
	_grounded = false


## of the thread behind him, never above its knot, INF where there is none
func _loose_height(at: Vector2) -> float:
	var line := thread.newest()
	if line == null or line.way != ThreadLine.Way.LOOSE or (at.x - line.left.x) * (at.x - line.right.x) > 0.0:
		return INF
	var height := maxf(lerpf(line.left.y, line.right.y, inverse_lerp(line.left.x, line.right.x, at.x)), line.left.y if _way > 0.0 else line.right.y)
	return height if height > global_position.y else INF


func _strike(rolls: bool) -> void:
	var player := GameManager.get_player()
	var body := player.body_rect()
	var near := global_position.clamp(body.position, body.end)
	var away := near.distance_to(global_position)
	var touching := away < radius - 2.0
	if touching and (deadly or crushes and rolls and (away < radius * OVER or _has_wall(body))):
		player.die()
	elif touching and not _touching and velocity.length() > 30.0:
		var side := signf(velocity.x) if velocity.x != 0.0 else signf(player.global_position.x - global_position.x)
		player.knockback(Vector2(side, 0.0), blow, true)
	_touching = touching


func _has_wall(body: Rect2) -> bool:
	var at := body.get_center()
	return _cast(at, at + Vector2(signf(at.x - global_position.x) * (body.size.x * 0.5 + 6.0), 0.0), walls)


func _cast(from: Vector2, to: Vector2, mask: int) -> bool:
	_ray.from = from
	_ray.to = to
	_ray.collision_mask = mask
	_hit = get_world_2d().direct_space_state.intersect_ray(_ray)
	return not _hit.is_empty()
