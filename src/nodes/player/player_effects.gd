class_name PlayerEffects
extends Node2D
## Small visual-only effects for the player: jump puff, landing dust and a death
## burst. Reads player state, never changes it.

const DOT: Texture2D = preload("res://dot.png")
const MIN_LANDING_SPEED: float = 120.0
const MIN_JUMP_SPEED: float = 60.0
# Physics ticks, so the pause follows game time and not the wall clock.
const DEATH_COOLDOWN_TICKS: int = 30

# Counters exist so tests (and curious humans) can see that effects fired.
var landing_count: int = 0
var jump_count: int = 0
var death_count: int = 0

var _player: CharacterBody2D
var _was_on_floor: bool = true
var _air_fall_speed: float = 0.0
var _last_death_tick: int = -DEATH_COOLDOWN_TICKS
var _landing_dust: CPUParticles2D
var _jump_puff: CPUParticles2D


func _ready() -> void:
	_player = get_parent() as CharacterBody2D
	_landing_dust = _make_puff(7, 0.35, 28.0, 50.0)
	_jump_puff = _make_puff(4, 0.25, 20.0, 40.0)
	add_child(_landing_dust)
	add_child(_jump_puff)
	if _player and _player.has_signal("player_death"):
		_player.connect("player_death", _on_player_death)


func _physics_process(_delta: float) -> void:
	if _player == null:
		return
	var on_floor := _player.is_on_floor()
	if on_floor and not _was_on_floor:
		# The player has already stopped by now, so use the fall speed we saw
		# while airborne.
		if _air_fall_speed > MIN_LANDING_SPEED:
			landing_count += 1
			_landing_dust.amount = 5 + int(clampf(_air_fall_speed / 150.0, 0.0, 4.0))
			_landing_dust.restart()
	elif not on_floor and _was_on_floor:
		if _player.velocity.y < -MIN_JUMP_SPEED:
			jump_count += 1
			_jump_puff.restart()
	if on_floor:
		_air_fall_speed = 0.0
	else:
		_air_fall_speed = maxf(_air_fall_speed, _player.velocity.y)
	_was_on_floor = on_floor


func _on_player_death() -> void:
	var now := Engine.get_physics_frames()
	if now - _last_death_tick < DEATH_COOLDOWN_TICKS:
		return
	_last_death_tick = now
	death_count += 1
	_spawn_death_burst(_player.global_position + Vector2(0, -14))
	var camera = _player.get_node_or_null("Camera2D")
	if camera and camera.has_method("shake"):
		camera.shake(3.0, 0.25)


# The burst lives in the level, not on the player, because the player is moved
# to the respawn point right after dying and would drag its particles along.
func _spawn_death_burst(world_pos: Vector2) -> void:
	var burst := CPUParticles2D.new()
	burst.texture = DOT
	burst.one_shot = true
	burst.emitting = true
	burst.amount = 14
	burst.lifetime = 0.55
	burst.explosiveness = 1.0
	burst.direction = Vector2(0, -1)
	burst.spread = 180.0
	burst.initial_velocity_min = 40.0
	burst.initial_velocity_max = 110.0
	burst.gravity = Vector2(0, 220)
	burst.scale_amount_min = 0.8
	burst.scale_amount_max = 1.6
	burst.color = Color(1.0, 0.45, 0.35)
	burst.color_ramp = _fade_ramp(Color(1.0, 0.45, 0.35))
	burst.z_index = 2
	var parent := get_tree().current_scene
	if parent == null:
		return
	parent.add_child(burst)
	burst.global_position = world_pos
	get_tree().create_timer(burst.lifetime + 0.2).timeout.connect(burst.queue_free)


func _make_puff(amount: int, lifetime: float, v_min: float, v_max: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = DOT
	p.one_shot = true
	p.emitting = false
	p.amount = amount
	p.lifetime = lifetime
	p.explosiveness = 0.9
	p.local_coords = false # stay where they were spawned while the player moves on
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.initial_velocity_min = v_min * 0.4
	p.initial_velocity_max = v_max
	p.gravity = Vector2(0, -25)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(5, 1)
	p.color = Color(0.85, 0.85, 0.8)
	p.color_ramp = _fade_ramp(Color(0.85, 0.85, 0.8))
	p.z_index = 0
	return p


func _fade_ramp(tint: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(tint, 0.9))
	g.set_color(1, Color(tint, 0.0))
	return g
