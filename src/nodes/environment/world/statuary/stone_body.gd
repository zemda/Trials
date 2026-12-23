class_name StoneBody
extends CharacterBody2D
## Somebody who turned to stone in the middle of a leap. It hangs there as long as he looks at it, behind his back it falls
## and stands where it lands. Its head is a floor from above. Its place is where the feet are.

signal landed
signal crumbled
signal sank

const GROUP := &"stone_body"
const HEART := Vector2(0.0, -18.0)
const FALL_MARGIN := 64.0
## px/s below which it only sat down
const SOFT := 60.0
## px off its middle where he still stands on what one can see, further out it leans under him, px per s
const SURE := 17.0
const LEANS := 60.0

## px/s it had when it turned to stone, the pose comes from that, none stands
@export var leap := Vector2.ZERO
@export_range(-1, 1, 2) var facing := 1
## from the start, or only once somebody has turned into it
@export var there := true
## hangs wherever he looks until he has stood on it
@export var sleeps := true
@export_group("Falling")
## px to both sides of its middle where he still holds it
@export var near := 20.0
@export var gravity := 980.0
@export var fastest := 600.0

var _gaze: PlayerGaze
var _player: Player
var _look := 1.0
var _asleep := false
var _lean := 0.0
## had ground under its feet when it turned to stone, so it goes with that
var _stood := false
var _deepest := INF
var _first_pose: RigPose

@onready var _home := position
@onready var _skin: StoneSkin = $Skin
@onready var _floor: AnimatableBody2D = $Floor
@onready var _head: CollisionShape2D = $Floor/Shape
@onready var _crumbs: CPUParticles2D = $Crumbs
@onready var _dust: CPUParticles2D = $Dust
@onready var _rubble: CPUParticles2D = $Rubble


func _enter_tree() -> void:
	add_to_group(GROUP)
	add_to_group(SwitchPlate.STONES)
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	process_physics_priority = -20


func _ready() -> void:
	set_process(false)
	_gaze = PlayerGaze.of(self)
	_player = GameManager.get_player()
	_floor.add_to_group(RecallTrail.NO_GROUND)
	add_collision_exception_with(_floor)
	var level := get_tree().current_scene as LevelManager
	if level != null:
		_deepest = level.respawn_height + FALL_MARGIN
	if there:
		_first_pose = StoneSkin.pose_of(self, leap, facing)
	reset()


func _physics_process(delta: float) -> void:
	if _asleep:
		_asleep = not _carries()
		return
	_look = 1.0 if _is_held() else maxf(_look - delta / PlayerGaze.HOLDS, 0.0)
	_crumbs.emitting = _look < 1.0 and not is_on_floor()
	if _look > 0.0 and not is_on_floor() and not _stood:
		velocity = Vector2.ZERO
		return
	_stood = false
	velocity.y = minf(velocity.y + gravity * delta, fastest)
	var speed := velocity.y
	move_and_slide()
	if is_on_floor() and speed > SOFT:
		_dust.restart()
		landed.emit()
	elif position.y > _deepest:
		vanish()
		sank.emit()


func _process(delta: float) -> void:
	var off := _player.global_position.x - global_position.x if _carries() else 0.0
	_lean = move_toward(_lean, signf(off) * maxf(absf(off) - SURE, 0.0), LEANS * delta)
	_skin.position.x = _lean + (0.0 if _asleep or is_on_floor() else PlayerGaze.shiver(_look))
	_skin.light(_gaze.eyes(), 1.0 if _asleep or _gaze.sees(global_position) else _look, global_position)


## somebody turns to stone here, in this pose
func appear(feet: Vector2, pose: RigPose, on_ground := false) -> void:
	global_position = feet
	velocity = Vector2.ZERO
	_look = 1.0
	_asleep = sleeps
	_stood = on_ground
	_skin.set_pose(pose)
	_exist(true)
	reset_physics_interpolation()


## something comes up under its feet and takes it along
func stand_on(floor_y: float) -> void:
	if _asleep:
		_asleep = false
		_stood = true
		global_position.y = minf(global_position.y, floor_y)


func vanish() -> void:
	_exist(false)


func crumble() -> void:
	if visible:
		_rubble.global_position = heart()
		_rubble.restart()
		vanish()
		crumbled.emit()


func heart() -> Vector2:
	return global_position + HEART


func press_rect() -> Rect2:
	return Rect2(global_position - Vector2(7.0, 4.0), Vector2(14.0, 5.0)) if visible else Rect2()


func reset() -> void:
	position = _home
	if there:
		appear(global_position, _first_pose)
	else:
		vanish()


func _exist(on: bool) -> void:
	visible = on
	_head.set_deferred(&"disabled", not on)
	_crumbs.emitting = false
	set_physics_process(on)


func _is_held() -> bool:
	return absf(_player.global_position.x - global_position.x) <= near or _gaze.holds(heart()) or _carries()


func _carries() -> bool:
	var size := (_head.shape as RectangleShape2D).size
	var top := Rect2(_head.global_position - size * 0.5, size)
	var body := _player.body_rect()
	return absf(body.end.y - top.position.y) < 3.0 and body.position.x < top.end.x and body.end.x > top.position.x
