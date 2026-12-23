class_name Nerve
extends Area2D
## A pale knot in the rock. Once the hook bites it, the side it grows from is down. It works again when the player has stood.

signal struck
signal thudded

const LAYER := 1
const BEAT := 1.1
const LIMP_COLOR := Color(0.36, 0.3, 0.32)
## whatever wakes the beast calls wake() on these
const SLEEPERS := &"sleeping_nerves"

## how far the knot hangs from the rock, so that it looks out of the teeth around it
@export_range(0.0, 64.0, 1.0, "suffix:px") var stem := 0.0
## how far from the knot the hook still bites
@export_range(14.0, 32.0, 1.0, "suffix:px") var catch := 14.0
## for a nerve in a wall: the room it turns by a quarter while the player is in it, and the way from there to the turned one
@export var room := Rect2()
@export var turned_to := Transform2D.IDENTITY
## grey until something wakes it, the hook only thuds on it
@export var asleep := false
## awake at the flag, so death and a save leave it so
@export_storage var kept_awake := false

var _spent := false
var _awake := false
var _thud: Tween
var _in_room := true
var _aim := HookPoint.Aim.NONE
var _clock := 0.0

@onready var _halls := TurningHalls.of(self)
@onready var _knot: Node2D = $Knot
@onready var _reticle: AimLockReticle = $Lock


func _ready() -> void:
	for part: Node2D in [$Bite, _knot, _reticle]:
		part.position.y += stem
	var bite := CircleShape2D.new()
	bite.radius = catch
	($Bite as CollisionShape2D).shape = bite
	($Cord as Sprite2D).region_rect.size.y = stem
	_reticle.layout = _place_lock
	_halls.landed.connect(_rest.bind(false))
	set_physics_process(room.has_area())
	_awake = not asleep or kept_awake
	if asleep:
		add_to_group(SLEEPERS)
		add_to_group(LevelManager.RESETS)
		add_to_group(LevelManager.KEEPS)
	_rest(false)


## what is down after the bite
func side() -> Vector2:
	return -global_transform.y.normalized()


func is_live() -> bool:
	return _awake and not _spent and _in_room and side().y < 0.5


func wake() -> void:
	set_awake(true)


func set_awake(awake: bool) -> void:
	if awake == _awake:
		return
	_awake = awake
	_rest(_spent)


func keep() -> void:
	kept_awake = _awake


func reset() -> void:
	_awake = not asleep or kept_awake
	_rest(false)


func hit_by_hook() -> void:
	if _awake:
		return
	thudded.emit()
	if _thud != null:
		_thud.kill()
	_knot.position = Vector2(0.0, stem - 3.0)
	_thud = create_tween()
	_thud.tween_property(_knot, "position:y", stem, 0.25).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func hook_attached(hook: GrapplingHook) -> void:
	_rest(true)
	struck.emit()
	hook.update_rope()
	hook.cleanup_current_hook()
	if side().y < -0.5:
		_halls.turn_over()
	else:
		_halls.stand_up(turned_to)


func set_aim(state: HookPoint.Aim, _world_spot := Vector2.ZERO) -> void:
	if state == _aim:
		return
	_aim = state
	_reticle.set_aim(state)


func _physics_process(_delta: float) -> void:
	if room.has_point(_halls.mirror.upright()) != _in_room:
		_in_room = not _in_room
		_rest(_spent)


func _process(delta: float) -> void:
	_clock += delta
	_reticle.advance(delta, false)
	var beat := fposmod(_clock, BEAT)
	_knot.scale = Vector2.ONE * (1.0 + 0.16 * (exp(-beat * 9.0) + 0.6 * exp(-absf(beat - 0.26) * 12.0)))


func _rest(spent: bool) -> void:
	_spent = spent
	var live := is_live()
	collision_layer = LAYER if live or not _awake else 0
	if live:
		add_to_group(GrapplingHook.HOOKABLE)
	else:
		remove_from_group(GrapplingHook.HOOKABLE)
		set_aim(HookPoint.Aim.NONE)
		_reticle.visible = false
		_knot.scale = Vector2.ONE * 0.8
	_knot.modulate = Color.WHITE if live else LIMP_COLOR
	set_process(live)


func _place_lock(gap: float) -> void:
	var reach := 11.0 + gap
	for corner: Sprite2D in _reticle.get_children():
		var outward := Vector2(-1.0 if not corner.flip_h else 1.0, -1.0 if not corner.flip_v else 1.0)
		corner.position = outward * reach + (outward - Vector2.ONE) * AimLockReticle.SIZE * 0.5
