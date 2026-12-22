class_name ChurchBell
extends CharacterBody2D

signal struck(at: Vector2)
signal tolled
signal slides(on: bool)

const TILE := 16.0
const GRAVITY := 980.0
const MAX_FALL := 600.0
const REACH := 1000.0
const HEARD := 120.0
const SHAKE := 9.0
const SHAKE_TIME := 0.45
const ROLL_SPEED := 200.0

## in tiles, a hole this wide lets it through
@export var size := Vector2(7.0, 4.0)
## tiles it rolls along the first rock it lands on, right is positive
@export var rolls := 0.0

@export_storage var rung := false
## where it has come to lie, in the upright hall
@export_storage var rest := Vector2.INF
@export_storage var kept_rung := false

var _home: Vector2
# a death moves it between the halls too, that must not set it off
var _turned := false
var _to_roll := 0.0
var _rolling := false

@onready var _player: Player = GameManager.get_player()
@onready var _halls := TurningHalls.of(self)


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.KEEPS)
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	_home = global_position
	var box := RectangleShape2D.new()
	# or it catches on the sides of a hole as wide as itself
	box.size = size * TILE - Vector2(4.0, 0.0)
	($Shape as CollisionShape2D).shape = box
	struck.connect(Heartbeat.of(self).hurt.emit)
	tolled.connect(get_tree().call_group.bind(Nerve.SLEEPERS, &"wake"))
	_to_roll = rolls * TILE
	_halls.turned.connect(func() -> void: _turned = true)
	set_physics_process(false)


func keep() -> void:
	kept_rung = rung


func reset() -> void:
	velocity = Vector2.ZERO
	if not kept_rung:
		rung = false
		rest = Vector2.INF
	_to_roll = rolls * TILE
	_slide(false)
	global_position = rest if rest.is_finite() else _home
	reset_physics_interpolation()
	# a flag taken mid fall keeps that it has rung but no place to lie
	set_physics_process(rung and not rest.is_finite())


func _physics_process(delta: float) -> void:
	var below := move_and_collide(Vector2.DOWN * REACH, true)
	if below != null and below.get_collider() == _player:
		velocity = Vector2.ZERO
		return
	if _rolling:
		_roll(delta)
		return
	velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL)
	var hit := move_and_collide(velocity * delta)
	if hit == null:
		return
	var skin := hit.get_collider() as ThinSkin
	if velocity.y > HEARD:
		_strike(hit.get_position())
	if skin != null:
		skin.tear()
		return
	velocity = Vector2.ZERO
	if _to_roll != 0.0:
		_slide(true)
		return
	set_physics_process(false)
	if rung:
		rest = _halls.mirror.picture() * global_position


func _roll(delta: float) -> void:
	var from := global_position.x
	move_and_collide(Vector2(clampf(_to_roll, -ROLL_SPEED * delta, ROLL_SPEED * delta), 0.0))
	_to_roll -= global_position.x - from
	if absf(_to_roll) < 1.0:
		global_position.x += _to_roll
		_to_roll = 0.0
		_slide(false)


func _slide(on: bool) -> void:
	if _rolling != on:
		_rolling = on
		slides.emit(on)


func _strike(at: Vector2) -> void:
	_player.camera.shake(SHAKE, SHAKE_TIME)
	struck.emit(at)
	if not rung:
		rung = true
		tolled.emit()


func _on_crossed(map: Transform2D) -> void:
	velocity = map.basis_xform(velocity)
	# once it has come to lie it stays
	if rest.is_finite():
		pass
	elif _turned:
		# a turn in another hall does not set it off
		set_physics_process(is_physics_processing() or _halls.mirror.shares_frame(global_position))
	elif rung:
		move_and_collide(Vector2.DOWN * REACH)
		reset_physics_interpolation()
	_turned = false
