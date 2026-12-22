class_name LooseShip
extends AnimatableBody2D

signal struck(at: Vector2)
signal corked

const GRAVITY := 900.0
const ROOM := 14.0
const BOUNCE := 0.22
const STILL := 0.12
const SHAKE := 9.0
const SHAKE_TIME := 0.45

## px from its ground to the ceiling
@export var height := 384.0
## px right of the keel's middle
@export var stern_at := 96.0
@export var stern_lands := 0.0
@export var bow_at := -196.0
## what the bow hangs on, and what the hull turns about in the end
@export var bow_hold := Vector2(-186.0, 0.0)
@export var weight_at := Vector2(6.0, -84.0)
## px from the keel's middle to the far edge of the hole it slides into once he is out, 0 for none
@export var corks_at := 0.0

var pose := Transform2D.IDENTITY
var spin := 0.0

var _home: Transform2D
var _outline: PackedVector2Array
var _halls: TurningHalls

@onready var _player: Player = GameManager.get_player()
@onready var pull := 0.75 * GRAVITY / (weight_at - bow_hold).length()
@onready var _strands: Array[Node] = $Strands.get_children()
@onready var _fsm: FSM = $FSM


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _ready() -> void:
	_home = global_transform
	var points := PackedVector2Array()
	for part: CollisionPolygon2D in find_children("*", "CollisionPolygon2D"):
		points.append_array(part.polygon)
	_outline = Geometry2D.convex_hull(points)
	_halls = TurningHalls.of(self)
	struck.connect(Heartbeat.of(self).hurt.emit)
	_fsm.host = self
	# only the twin in the turned hall can fall
	set_physics_process(global_transform.determinant() < 0.0)


func reset() -> void:
	pose = Transform2D.IDENTITY
	spin = 0.0
	_fsm.change_state_to_default()
	_place()
	for strand: Sinew in _strands:
		strand.heal()


func _physics_process(delta: float) -> void:
	_fsm.step(delta)


func is_turned_over() -> bool:
	return _halls.mirror.over


# a turn in another hall does not concern her
func is_turned_in_her_hall() -> bool:
	return is_turned_over() and _halls.mirror.shares_frame(_home * weight_at)


func player_at() -> float:
	return _player.global_position.x - _home.origin.x


## he has left through the ceiling it lies against
func is_left_behind() -> bool:
	return (_home.affine_inverse() * _player.body_rect()).end.y < -height


func far_end() -> float:
	var least := INF
	for point in _outline:
		least = minf(least, (pose * point).x)
	return least


func tear(side: float) -> void:
	spin = 0.0
	for strand: Sinew in _strands:
		if signf(strand.position.x) != side:
			strand.snap()


func move(next: Transform2D, next_spin: float) -> void:
	pose = next
	spin = next_spin
	_place()


func hit(corner: Vector2) -> void:
	if absf(spin) > 0.6:
		_player.camera.shake(SHAKE, SHAKE_TIME)
		struck.emit(global_transform * corner)
	spin *= -BOUNCE


func touches() -> bool:
	return (pose * tip(pose)).y <= -height + 1.5


func tip(at: Transform2D) -> Vector2:
	var best := _outline[0]
	for point in _outline:
		if (at * point).y < (at * best).y:
			best = point
	return best


# the way he still has to go counts as he does
func is_in_way(next: Transform2D, out: float) -> bool:
	var body := _home.affine_inverse() * _player.body_rect()
	var way := body.expand(Vector2(minf(out, body.position.x), body.position.y)).grow(ROOM)
	var corners := PackedVector2Array([way.position, Vector2(way.end.x, way.position.y), way.end, Vector2(way.position.x, way.end.y)])
	return not Geometry2D.intersect_polygons(corners, next * _outline).is_empty()


func _place() -> void:
	global_transform = _home * pose
	for strand: Sinew in _strands:
		strand.stretch()
