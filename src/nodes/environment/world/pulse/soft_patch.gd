class_name SoftPatch
extends Area2D

## 1 with him on it
signal flung(force: float)
signal slips

const LAYER := 1
const THROW := 620.0
const WIND_UP := 0.05
const HOLD := 1.2
const QUIVER := 0.3
const STIFFNESS := 520.0
const DAMPING := 13.0
const DRAWN_IN := 0.45
const PULLED := 1.45
const KICK := 26.0
const BREATH := 0.05
const LOCK := Vector2(38.0, 9.0)
const CELL := 16.0
const WALL_LIFT := 0.34
const DRAWN_FOR := 5.0
const SKINS := "res://assets/sprites/world/pulse/patch/%d.svg"

## tiles along, turn the node for a wall or a ceiling
@export var long := 5.0
## tiles its picture is made for
@export var drawn_for := 5.0
## throws nobody before he has left it on his own, for the one a flag stands on
@export var sleeps := false

var _reach: Rect2
var _swell := 1.0
var _speed := 0.0
var _held := 0.0
var _clock := 0.0
var _heart: Heartbeat
var _hook: GrapplingHook
var _spent := false
var _aim := HookPoint.Aim.NONE
var _asleep := false
var _stood_on := false

@onready var _player: Player = GameManager.get_player()
@onready var _shape: CollisionShape2D = $Shape
@onready var _skin: Sprite2D = $Skin
@onready var _reticle: AimLockReticle = $Lock
@onready var _seen: VisibleOnScreenNotifier2D = $Seen


func _ready() -> void:
	_heart = Heartbeat.of(self)
	_heart.beat.connect(set_physics_process.bind(true))
	_seen.screen_entered.connect(set_physics_process.bind(true))
	_find_skin()
	_stretch()
	_reticle.layout = _place_lock
	_rest(false)
	if sleeps:
		add_to_group(LevelManager.RESETS)
		reset()


func reset() -> void:
	_asleep = sleeps
	_stood_on = false


func up() -> Vector2:
	return -global_transform.y.normalized()


func hook_attached(hook: GrapplingHook) -> void:
	_hook = hook
	_held = 0.0
	set_physics_process(true)


func hook_released(_old: GrapplingHook) -> void:
	_hook = null
	_rest(true)


func set_aim(state: HookPoint.Aim, world_spot := Vector2.ZERO) -> void:
	if state == HookPoint.Aim.LOCKED:
		var room := maxf(long * CELL * 0.5 - LOCK.x, 0.0)
		_reticle.position.x = clampf(to_local(world_spot).x, -room, room)
	if state == _aim:
		return
	_aim = state
	_reticle.set_aim(state)


func _physics_process(delta: float) -> void:
	_clock += delta
	if _asleep:
		_sleep()
	var drawn := not _asleep and _heart.age < WIND_UP
	if not drawn and not _asleep and _heart.age - delta < WIND_UP:
		_throw()
	if _hook != null:
		_held += delta
		if _held >= HOLD - QUIVER and _held - delta < HOLD - QUIVER:
			slips.emit()
		if _held >= HOLD:
			_hook.cleanup_current_hook()
	elif _spent and _player.is_on_floor():
		_rest(false)
	_breathe(drawn, delta)
	if _hook == null and not _spent and _heart.age > Heartbeat.SLACK and not _seen.is_on_screen():
		set_physics_process(false)


func _process(delta: float) -> void:
	_reticle.advance(delta, false)


func _sleep() -> void:
	if _player.is_on_floor():
		_stood_on = _reach.intersects(_player.body_rect())
	elif _stood_on:
		_asleep = false


func _throw() -> void:
	_speed = KICK
	var has_him := _hook != null or _reach.intersects(_player.body_rect())
	flung.emit(1.0 if has_him else 0.3)
	if has_him:
		var out := up()
		var run := _player.velocity.slide(out)
		# out of a wall his own speed is gone
		if absf(out.x) > 0.7:
			out = (out + Vector2.UP * WALL_LIFT).normalized()
			run = Vector2.ZERO
		_player.launch(run + out * THROW)
		_rest(true)


# the cushion painted for its length, if the scene did not give it another one
func _find_skin() -> void:
	var file := SKINS % roundi(long)
	if drawn_for != DRAWN_FOR or not _common_skin() or not ResourceLoader.exists(file):
		return
	drawn_for = roundf(long)
	_skin.texture = load(file)
	_skin.offset.x = _skin.texture.get_width() * -0.5


func _common_skin() -> bool:
	return _skin.texture != null and _skin.texture.resource_path.get_file().get_basename() == "soft_patch"


func _stretch() -> void:
	var box := RectangleShape2D.new()
	box.size = Vector2(long * CELL - 4.0, (_shape.shape as RectangleShape2D).size.y)
	_shape.shape = box
	_reach = global_transform * (_shape.transform * box.get_rect())
	_seen.rect = Rect2(-long * CELL * 0.5 - CELL, -2.0 * CELL, long * CELL + 2.0 * CELL, 3.0 * CELL)
	var count := maxi(roundi(long / drawn_for), 1)
	if is_equal_approx(long, drawn_for):
		return
	var part := long * CELL / count
	for index in count:
		var piece := Sprite2D.new()
		piece.texture = _skin.texture
		piece.centered = false
		piece.offset = _skin.offset
		piece.scale.x = part / (drawn_for * CELL)
		piece.position.x = (index - (count - 1) * 0.5) * part
		_skin.add_child(piece)
	_skin.self_modulate.a = 0.0


func _breathe(drawn: bool, delta: float) -> void:
	var goal := DRAWN_IN if drawn else 1.0 + BREATH * sin(_clock * 1.7)
	if _hook != null:
		goal = PULLED + (0.12 * sin(_clock * 70.0) if _held > HOLD - QUIVER else 0.0)
	_speed += ((goal - _swell) * STIFFNESS - _speed * DAMPING) * delta
	_swell += _speed * delta
	_skin.scale = Vector2(1.0 + (1.0 - _swell) * 0.12, maxf(_swell, 0.2))


func _rest(spent: bool) -> void:
	_spent = spent
	collision_layer = 0 if spent else LAYER
	if spent:
		remove_from_group(GrapplingHook.HOOKABLE)
		set_aim(HookPoint.Aim.NONE)
	else:
		add_to_group(GrapplingHook.HOOKABLE)
	_reticle.visible = not spent and _aim != HookPoint.Aim.NONE
	set_process(not spent)


func _place_lock(gap: float) -> void:
	for corner: Sprite2D in _reticle.get_children():
		var outward := Vector2(-1.0 if not corner.flip_h else 1.0, -1.0 if not corner.flip_v else 1.0)
		corner.position = outward * (LOCK + Vector2.ONE * gap) + (outward - Vector2.ONE) * AimLockReticle.SIZE * 0.5
