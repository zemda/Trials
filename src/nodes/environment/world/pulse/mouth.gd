class_name Mouth
extends StaticBody2D

## toothed is false for one that only chews
signal gaped(toothed: bool)
signal closed
signal snapped
signal trembled(toothed: bool)

const CELL := 16.0
const LIP := 16.0
const LIFT := 24.0
const MARGIN := 1.5
const NEAR := 48.0

## tiles across the lips
@export var wide := 5.0
## tiles of gullet behind the lips
@export var throat := 4.0
## tiles the teeth stand out before the lips
@export var reach := 0.0
## tiles across those teeth
@export var jaws := 2.0
## rests shut, a beat opens it
@export var bites := false
## chews him and spits him out instead of killing
@export var toothless := false

var _open := false
var _trembles := false
var _heart: Heartbeat

@onready var _player: Player = GameManager.get_player()
@onready var _lips: CollisionShape2D = $Lips
@onready var _near: Area2D = $Near
@onready var _look: MouthLook = $Look
@onready var _chew: MouthChew = $Chew


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	_heart = Heartbeat.of(self)
	_heart.beat.connect(set_physics_process.bind(true))
	_lips.shape = _box(Vector2(wide * CELL, LIP))
	_lips.position = Vector2(0.0, LIP * 0.5)
	var area := Rect2(-maxf(wide, jaws) * CELL * 0.5, -reach * CELL, maxf(wide, jaws) * CELL, (reach + maxf(throat, 1.0)) * CELL).grow(NEAR)
	var sense: CollisionShape2D = _near.get_node(^"Shape")
	sense.shape = _box(area.size)
	sense.position = area.get_center()
	_near.body_entered.connect(func(_body: Node2D) -> void: set_physics_process(true))
	_turn(not bites)


func _physics_process(_delta: float) -> void:
	var open := _heart.is_tense() == bites
	if open != _open:
		_turn(open)
		if not open:
			_chew.release()
			_lift()
	if _heart.is_trembling() != _trembles:
		_trembles = not _trembles
		if _trembles:
			trembled.emit(not toothless)
	# started without the menu the player comes after the level
	if _open and _player.is_node_ready() and not _player.is_dead and not _player.is_carried and _has_him():
		if toothless:
			_chew.take(_player, self)
		else:
			_player.die()
	var turned := _turned()
	var shut := 1.0 - turned if bites else turned
	_look.pose(_chew.bite() if _chew.is_busy() else shut, sin(_heart.age * 90.0) * 1.5 if _heart.is_trembling() else 0.0)
	if _heart.age > Heartbeat.SLACK and not _chew.is_busy() and not _near.has_overlapping_bodies():
		set_physics_process(false)


func reset() -> void:
	_chew.release()
	set_physics_process(true)


func _turned() -> float:
	var age := _heart.age
	if age >= Heartbeat.SLACK:
		return 0.0
	return minf(minf(age / Heartbeat.TENSE, (Heartbeat.SLACK - age) / 0.06), 1.0)


func _turn(open: bool) -> void:
	_open = open
	_lips.disabled = open and not bites
	if open:
		gaped.emit(not toothless)
	elif bites:
		snapped.emit()
	else:
		closed.emit()


func _local_body() -> Rect2:
	return global_transform.affine_inverse() * _player.body_rect()


func _has_him() -> bool:
	var body := _local_body().grow(-MARGIN)
	var half := wide * CELL * 0.5
	if throat * CELL > LIFT and Rect2(-half, LIFT, half * 2.0, throat * CELL - LIFT).intersects(body):
		return true
	return reach > 0.0 and Rect2(-jaws * CELL * 0.5, -reach * CELL, jaws * CELL, reach * CELL).intersects(body)


func _lift() -> void:
	var body := _local_body()
	var half := wide * CELL * 0.5
	var down := body.end.y
	if body.end.x <= -half or body.position.x >= half or down <= 0.0 or body.position.y >= maxf(throat * CELL, LIP):
		return
	if down > LIFT and not toothless:
		return
	var out := global_transform.basis_xform(Vector2.UP)
	_player.global_position += out * down
	if _player.velocity.dot(out) < 0.0:
		_player.velocity = _player.velocity.slide(out)


func _box(size: Vector2) -> RectangleShape2D:
	var box := RectangleShape2D.new()
	box.size = size
	return box
