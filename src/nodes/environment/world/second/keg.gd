class_name Keg
extends WreckPiece
## goes off on its room's time, `speed` is how fast its ring of air grows
## the ring picks up whoever it meets off the ground, carries him on its front for a moment and throws him, once

const NEVER := -1
const CARRY_TICKS := 6
const WAKE_TICKS := 16

## how far the ring gets, in tiles
@export var reach := 14.0
## goes off again after this many seconds of air, 0 for never
@export var every := 0.0
## only when something calls `go_off`
@export var waits := false
## px per second
@export var force := 900.0
## the share of it that goes up, wherever he is thrown
@export var lift := 0.5
## px per second squared his keys give him on top while the blow carries him, at that speed they would not change a thing
@export var ride := 300.0
## how strong its ring looks while the world stands
@export_range(0.0, 1.0) var at_rest := 1.0
@export var shake_strength := 5.0
@export var shake_time := 0.35

var _ticks := 0
var _first := 0
var _caught_at := NEVER
var _last_carried := 0
var _strength := 0.0
var _seen := 1.0:
	set(value):
		_seen = value
		_paint()
var _fading: Tween
var _player: Player:
	get:
		return GameManager.get_player()

@onready var _air: Control = $Air
@onready var _wake: CPUParticles2D = $Wake
@onready var _blow: AudioStreamPlayer2D = $Wake/Blow
@onready var _bang: AudioStreamPlayer2D = $Bang


func _ready() -> void:
	WorldLaw.of(self).flow_changed.connect(_settle_dust)
	_first = RoomClock.FOREVER if waits else roundi(delay * Engine.physics_ticks_per_second)
	_air.size = Vector2.ONE * 2.0 * reach * TILE
	_air.position = _air.size / -2.0
	super()
	if at_rest < 1.0:
		WorldLaw.of(self).flow_changed.connect(_on_flow_changed)


func go_off() -> void:
	_first = _ticks


# his dust, it does not wait for the ring's time
func _settle_dust(flow: int) -> void:
	if flow <= 0:
		_wake.emitting = false


func follow(ticks: int) -> void:
	super(ticks)
	var before := _ticks
	_ticks = ticks
	if waits and ticks < _first:
		_first = RoomClock.FOREVER
	if ticks < _caught_at or _born_at(ticks) > _caught_at:
		_caught_at = NEVER
	var radius := _radius_at(ticks)
	_show(radius)
	if ticks < before or _player.is_dead:
		return
	if _born_at(ticks) == ticks:
		_bang.play()
	if _caught_at == NEVER:
		_meet(_radius_at(before), radius)
	else:
		_carry(ticks - _caught_at)


func last_tick() -> int:
	if every > 0.0 or waits:
		return RoomClock.FOREVER
	return _first + ceili(reach / speed * Engine.physics_ticks_per_second)


func _meet(was: float, now: float) -> void:
	var here := _player.body_rect().get_center()
	if here.distance_to(global_position) > now or (here - _player.get_position_delta()).distance_to(global_position) <= was:
		return
	_caught_at = _ticks
	_last_carried = Engine.get_physics_frames()
	_player.launch(_away() * speed * TILE)
	_player.camera.shake(shake_strength, shake_time)
	_wake.global_position = here
	_wake.emitting = true
	_blow.play()


func _carry(since: int) -> void:
	# he came down or does something else, the ring goes on without him
	if Engine.get_physics_frames() != _last_carried + 1 or _player.fsm.current_state.state_name != &"JUMP":
		_wake.emitting = false
		return
	_last_carried += 1
	if since < CARRY_TICKS:
		_player.velocity = _away() * speed * TILE
	elif since == CARRY_TICKS:
		_player.launch((_away() + Vector2.UP * lift).normalized() * force)
	else:
		_player.velocity.x += PlayerState.input_axis() * ride / Engine.physics_ticks_per_second
	_wake.global_position = _player.body_rect().get_center()
	_wake.emitting = since < CARRY_TICKS + WAKE_TICKS


func _away() -> Vector2:
	return global_position.direction_to(_player.body_rect().get_center())


## when the ring that is out then left it
func _born_at(ticks: int) -> int:
	if every <= 0.0 or ticks < _first:
		return _first
	return ticks - (ticks - _first) % roundi(every * Engine.physics_ticks_per_second)


## in px, 0 when there is no ring
func _radius_at(ticks: int) -> float:
	var tiles := speed * RoomClock.seconds(ticks - _born_at(ticks))
	return tiles * TILE if tiles > 0.0 and tiles < reach else 0.0


func _show(radius: float) -> void:
	_air.visible = radius > 0.0
	if _air.visible:
		var look := _air.material as ShaderMaterial
		look.set_shader_parameter(&"radius", radius)
		_strength = clampf((reach * TILE - radius) / (3.0 * TILE), 0.0, 1.0)
		_paint()


func _paint() -> void:
	(_air.material as ShaderMaterial).set_shader_parameter(&"strength", _strength * _seen)


func _on_flow_changed(flow: int) -> void:
	if _fading != null:
		_fading.kill()
	_fading = create_tween()
	_fading.tween_property(self, "_seen", at_rest if flow == 0 else 1.0, 0.25)
