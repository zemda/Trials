class_name PushedCrate
extends AnimatableBody2D
## A crate in a groove. He pushes it along, his old self pushes it to where he did. Turned over, it falls out where the groove ends.

signal fell(crate: PushedCrate)
signal slid

const FEET := 3.0
const HALF_HIM := 7.0
const HIGH_HIM := 31.0

@export var house: TurnedSet
## px of a side
@export var side := 32.0
## px the groove goes on from its middle
@export var groove := 256.0
## px/s it can be pushed
@export var pushed_by := 144.0

var _home := Vector2.ZERO
var _speed := 0.0
var _is_loose := false

@onready var _shape: CollisionShape2D = $Shape


func _ready() -> void:
	# after him, it holds him back
	process_physics_priority = 5
	_home = position
	var box := RectangleShape2D.new()
	box.size = Vector2.ONE * side
	_shape.shape = box
	house.went_back.connect(_be_new)
	house.stage.cast.round_began.connect(_be_new)


## what it fell on holds it
func lies() -> void:
	_is_loose = false


func _be_new() -> void:
	position = _home
	_speed = 0.0
	_is_loose = false
	_shape.global_transform = Transform2D(0.0, global_position)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if _is_loose:
		_speed += FallingPiece.GRAVITY * delta
		global_position.y += _speed * delta
	elif house.is_turned:
		_follow_the_puppets()
	_meet(house.stage.player, pushed_by * delta if not house.is_turned else 0.0)


func _follow_the_puppets() -> void:
	if position.x >= _home.x + groove:
		return
	var before := position.x
	for puppet in house.stage.cast.puppets:
		if not puppet.is_held and absf(puppet.global_position.y - global_position.y) < side:
			position.x = clampf(puppet.global_position.x + HALF_HIM + side / 2.0, position.x, _home.x + groove)
	if position.x != before:
		slid.emit()
	if position.x >= _home.x + groove:
		_is_loose = true
		fell.emit(self)


## a wall that gives way as far as most
func _meet(player: Player, most: float) -> void:
	var feet := player.global_position.y + FEET
	if feet <= global_position.y - side / 2.0 + 4.0 or feet - HIGH_HIM >= global_position.y + side / 2.0:
		return
	var away := player.global_position.x - global_position.x
	var into := HALF_HIM + side / 2.0 - absf(away)
	if into <= 0.0 or player.is_dead:
		return
	var way := -signf(away)
	if player.is_on_floor() and signf(player.velocity.x) == way:
		var to := clampf(position.x + way * minf(into, most), _home.x, _home.x + groove)
		into -= absf(to - position.x)
		if to != position.x:
			slid.emit()
		position.x = to
		player.velocity.x = way * minf(absf(player.velocity.x), pushed_by)
	player.global_position.x -= way * into
