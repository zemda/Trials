class_name HoundEffects
extends Node2D

const DUST := preload("res://assets/sprites/enemy/hound/dust.svg")
const SLEEP_Z := preload("res://assets/sprites/enemy/hound/sleep_z.svg")
const POOL := 10
const DUST_LIFE := 0.3
const Z_LIFE := 1.3
const Z_EVERY := 1.4
const DUST_EVERY := 3
const SKID_DUST_SPEED := 40.0
const LANDING_DUST_SPEED := 220.0

var hound: Hound

var _sprites: Array[Sprite2D] = []
var _life := PackedFloat32Array()
var _age := PackedFloat32Array()
var _drift := PackedVector2Array()
var _z_clock := 0.0
var _ticks := 0
var _was_on_floor := true
var _fall_speed := 0.0


func setup(parent_hound: Hound) -> void:
	hound = parent_hound
	top_level = true
	global_position = Vector2.ZERO
	for i in POOL:
		var sprite := Sprite2D.new()
		sprite.visible = false
		add_child(sprite)
		_sprites.append(sprite)
		_life.append(0.0)
		_age.append(0.0)
		_drift.append(Vector2.ZERO)


func step(delta: float) -> void:
	_ticks += 1
	for i in POOL:
		if not _sprites[i].visible:
			continue
		_age[i] += delta
		if _age[i] >= _life[i]:
			_sprites[i].visible = false
			continue
		var fade := 1.0 - _age[i] / _life[i]
		_sprites[i].global_position += _drift[i] * delta
		_sprites[i].modulate.a = fade
	var current := hound.fsm.current_state
	var on_floor := hound.is_on_floor()
	if current is HoundSleep:
		_z_clock += delta
		if _z_clock >= Z_EVERY:
			_z_clock = 0.0
			_spawn(SLEEP_Z, hound.rig.head_point() + Vector2(hound.facing * 3.0, -7.0),
					Vector2(hound.facing * 6.0, -11.0), Z_LIFE, hound.accent)
	else:
		_z_clock = Z_EVERY * 0.6
	var skidding := on_floor and absf(hound.velocity.x) > SKID_DUST_SPEED \
			and (current is HoundRecover or (current is HoundHunt and hound.hunt.skidding))
	if skidding and _ticks % DUST_EVERY == 0:
		var direction := signf(hound.velocity.x)
		_spawn(DUST, hound.rig.front_foot_point(), Vector2(-direction * 25.0, -12.0), DUST_LIFE, Color.WHITE)
	if on_floor and not _was_on_floor and _fall_speed > LANDING_DUST_SPEED:
		var feet := hound.global_position + Vector2(0.0, hound.radius() - 2.0)
		_spawn(DUST, feet + Vector2(-6.0, 0.0), Vector2(-30.0, -8.0), DUST_LIFE, Color.WHITE)
		_spawn(DUST, feet + Vector2(6.0, 0.0), Vector2(30.0, -8.0), DUST_LIFE, Color.WHITE)
	if not on_floor:
		_fall_speed = maxf(hound.velocity.y, 0.0)
	_was_on_floor = on_floor


func _spawn(texture: Texture2D, at: Vector2, drift: Vector2, life: float, tint: Color) -> void:
	var slot := 0
	for i in POOL:
		if not _sprites[i].visible:
			slot = i
			break
		if _age[i] / _life[i] > _age[slot] / _life[slot]:
			slot = i
	var sprite := _sprites[slot]
	sprite.texture = texture
	sprite.global_position = at
	sprite.modulate = tint
	sprite.visible = true
	sprite.reset_physics_interpolation()
	_life[slot] = life
	_age[slot] = 0.0
	_drift[slot] = drift
