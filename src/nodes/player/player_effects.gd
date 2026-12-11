class_name PlayerEffects
extends Node2D
## Small visual-only effects for the player: jump puff, landing dust and a death
## burst. Reads player state, never changes it.

const DOT: Texture2D = preload("res://dot.png")
const MIN_LANDING_SPEED: float = 120.0
const MIN_JUMP_SPEED: float = 60.0
# Dust is kicked out to the left and to the right.
const SIDES: Array[float] = [-1.0, 1.0]
# Physics ticks, so the pause follows game time and not the wall clock.
const DEATH_COOLDOWN_TICKS: int = 30

# Counters exist so tests (and curious humans) can see that effects fired.
var landing_count: int = 0
var jump_count: int = 0
var death_count: int = 0

var _player: CharacterBody2D
var _was_on_floor: bool = true
var _air_fall_speed: float = 0.0
# Where the player last stood: a jump raises its dust there, not under the feet in the air.
var _floor_position: Vector2 = Vector2.ZERO
var _last_death_tick: int = -DEATH_COOLDOWN_TICKS
# One emitter per side, in the order of SIDES.
var _landing_dust: Array[CPUParticles2D] = []
var _jump_puff: Array[CPUParticles2D] = []


func _ready() -> void:
	_player = get_parent() as CharacterBody2D
	for side in SIDES:
		_landing_dust.append(_make_puff(side, 5, 0.4, 50.0, 110.0))
		_jump_puff.append(_make_puff(side, 3, 0.3, 30.0, 60.0))
	for puff in _landing_dust + _jump_puff:
		add_child(puff)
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
			# A harder landing raises more dust.
			var amount := 3 + int(clampf(_air_fall_speed / 150.0, 0.0, 4.0))
			for puff in _landing_dust:
				puff.amount = amount
			_raise_dust(_landing_dust, _player.global_position)
	elif not on_floor and _was_on_floor:
		if _player.velocity.y < -MIN_JUMP_SPEED:
			jump_count += 1
			_raise_dust(_jump_puff, _floor_position)
	if on_floor:
		_floor_position = _player.global_position
		_air_fall_speed = 0.0
	else:
		_air_fall_speed = maxf(_air_fall_speed, _player.velocity.y)
	_was_on_floor = on_floor


func _raise_dust(puffs: Array[CPUParticles2D], feet: Vector2) -> void:
	for i in puffs.size():
		puffs[i].global_position = feet + Vector2(SIDES[i] * 6.0, -1.0)
		puffs[i].restart()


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


# One side of a dust puff: it shoots out low along the floor, slows down quickly
# and rises a little while it fades.
func _make_puff(side: float, amount: int, lifetime: float, v_min: float, v_max: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = DOT
	p.one_shot = true
	p.emitting = false
	p.amount = amount
	p.lifetime = lifetime
	p.explosiveness = 0.95
	p.top_level = true # placed in the level by _raise_dust, the player moves on
	p.local_coords = false
	p.direction = Vector2(side, -0.3)
	p.spread = 22.0
	p.initial_velocity_min = v_min
	p.initial_velocity_max = v_max
	p.damping_min = v_max * 1.6
	p.damping_max = v_max * 2.4
	p.gravity = Vector2(0, -30)
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.4
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(2, 1)
	p.color = Color(0.85, 0.85, 0.8)
	p.color_ramp = _fade_ramp(Color(0.85, 0.85, 0.8))
	p.z_index = 0
	return p


func _fade_ramp(tint: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, Color(tint, 0.9))
	g.set_color(1, Color(tint, 0.0))
	return g
