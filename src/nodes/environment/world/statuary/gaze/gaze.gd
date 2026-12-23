class_name PlayerGaze
extends Node2D
## Which half of the world he looks at, the side of the last key to the left or right. Stone only moves in the other half.

signal turned

const GROUP := &"gaze"
## of his body, from its top
const EYES := 8.0
## px before him his eyes rest on
const AHEAD := 160.0
const DEAD_ZONE := 0.2
## s stone still holds after his look has left it
const HOLDS := 0.3
## s his light needs to come round with him
const SWEEP := 0.14
## s he has to look one way before it follows, when he turned twice within a moment
const SETTLES := 0.2
const MOMENT := 0.35

## 1 looks right, -1 left
@export_range(-1, 1, 2) var side := 1

## from -1 to 1, how far his light has come round. Only the picture waits for it, the rule does not
var light_side := 1.0
## masks see too
var others: Array[MaskLook] = []

var _first := 1
var _waits := 0.0
# s ago he turned
var _turned := 0.0
var _player: Player
var _sense: PlayerSense
var _aim_before: Callable


static func of(node: Node) -> PlayerGaze:
	return node.get_tree().get_first_node_in_group(GROUP) as PlayerGaze


## px a stone shakes to the side while its hold runs out, left goes from 1 to 0
static func shiver(left: float) -> float:
	return signf(sin(left * 24.0)) if left > 0.0 and left < 1.0 else 0.0


func _enter_tree() -> void:
	add_to_group(GROUP)
	add_to_group(LevelManager.RESETS)
	# stone hears of it in the same tick, and whoever paints his light in the same frame
	process_physics_priority = -30
	process_priority = -30


func _ready() -> void:
	_first = side
	light_side = side
	_player = GameManager.get_player()
	var rig := _player.get_node_or_null(^"Rig") as PlayerRig
	if rig != null and rig.sense != null:
		_sense = rig.sense
		_aim_before = _sense.aim
		_sense.aim = func() -> Vector2: return eyes() + Vector2(side * AHEAD, 0.0)


func _exit_tree() -> void:
	if _sense != null:
		_sense.aim = _aim_before


func _physics_process(_delta: float) -> void:
	var axis := Input.get_axis(&"move_left", &"move_right")
	if absf(axis) > DEAD_ZONE and is_instance_valid(_player) and not _player.is_dead:
		_look(signi(roundi(signf(axis))))


func _process(delta: float) -> void:
	_turned += delta
	if _turned >= _waits:
		light_side = move_toward(light_side, side, delta * 2.0 / SWEEP)


func eyes() -> Vector2:
	# a restart frees him while the level is still up
	if not is_instance_valid(_player):
		return global_position
	var body := _player.body_rect()
	return Vector2(body.get_center().x, body.position.y + EYES)


func sees(point: Vector2) -> bool:
	return (point.x - eyes().x) * side > 0.0


## whether anybody looks at it
func holds(point: Vector2) -> bool:
	return sees(point) or is_lit(point)


## whether a mask looks at it
func is_lit(point: Vector2) -> bool:
	for look in others:
		if look.lights(point):
			return true
	return false


## the mask he looks in the eyes
func met() -> MaskLook:
	for look in others:
		if look.is_met_by(side) and look.lights(eyes()):
			return look
	return null


func reset() -> void:
	_look(FlagSide.at(LevelManager.of(self).current_checkpoint(), _first))
	light_side = side


func _look(to: int) -> void:
	if to == side:
		return
	side = to
	_waits = SETTLES if _turned < MOMENT else 0.0
	_turned = 0.0
	turned.emit()
