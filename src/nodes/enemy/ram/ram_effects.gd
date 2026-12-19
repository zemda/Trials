class_name RamEffects
extends Node2D

const DUST := preload("res://assets/sprites/enemy/ram/dust.svg")
const DEBRIS := preload("res://assets/sprites/world/cracked_block_debris.svg")
const POOL := 24
const DUST_LIFE := 0.35
const DEBRIS_LIFE := 0.6
const GRAVITY := 520.0

var ram: Ram

var _sprites: Array[Sprite2D] = []
var _life := PackedFloat32Array()
var _age := PackedFloat32Array()
var _drift := PackedVector2Array()
var _heavy := PackedByteArray()
var _ticks := 0
var _scrapes := 0
var _was_on_floor := true
var _fall_speed := 0.0
var _rng := RandomNumberGenerator.new()


func setup(parent: Ram) -> void:
	ram = parent
	top_level = true
	global_position = Vector2.ZERO
	_rng.seed = 7
	for _i in POOL:
		var sprite := Sprite2D.new()
		sprite.visible = false
		add_child(sprite)
		_sprites.append(sprite)
		_life.append(0.0)
		_age.append(0.0)
		_drift.append(Vector2.ZERO)
		_heavy.append(0)
	ram.hit_wall.connect(_on_hit_wall)
	ram.died.connect(_on_died)
	ram.charge_started.connect(_on_charge_started)


func step(delta: float) -> void:
	_ticks += 1
	for i in POOL:
		if not _sprites[i].visible:
			continue
		_age[i] += delta
		if _age[i] >= _life[i]:
			_sprites[i].visible = false
			continue
		if _heavy[i] == 1:
			_drift[i].y += GRAVITY * delta
		_sprites[i].global_position += _drift[i] * delta
		_sprites[i].modulate.a = 1.0 - _age[i] / _life[i]
	var state := ram.state_name()
	var on_floor := ram.is_on_floor()
	var direction := float(ram.charge_direction)
	match state:
		&"WINDUP":
			var scrapes := ram.rig.paw_scrapes()
			if scrapes > _scrapes:
				_scrapes = scrapes
				var foot := ram.rig.front_foot_point() + Vector2(0.0, -1.0)
				_spawn(DUST, foot, Vector2(-direction * 45.0, -16.0), DUST_LIFE, false)
				_spawn(DUST, foot + Vector2(-direction * 3.0, 0.0), Vector2(-direction * 70.0, -26.0), DUST_LIFE * 0.8, false)
				_spawn(DUST, ram.rig.snout_point(), Vector2(direction * 24.0, 10.0), DUST_LIFE * 0.7, false)
		&"CHARGE":
			if on_floor and _ticks % 3 == 0:
				_spawn(DUST, ram.rig.hind_foot_point() + Vector2(0.0, -1.0), Vector2(-direction * 30.0, -14.0), DUST_LIFE, false)
		&"SKID":
			if on_floor and absf(ram.velocity.x) > 40.0 and _ticks % 2 == 0:
				_spawn(DUST, ram.rig.front_foot_point() + Vector2(direction * 2.0, -1.0), Vector2(direction * 40.0, -20.0), DUST_LIFE, false)
	if state != &"WINDUP":
		_scrapes = 0
	if on_floor and not _was_on_floor and _fall_speed > 200.0:
		var feet := ram.global_position + Vector2(0.0, -2.0)
		_spawn(DUST, feet + Vector2(-12.0, 0.0), Vector2(-40.0, -10.0), DUST_LIFE, false)
		_spawn(DUST, feet + Vector2(12.0, 0.0), Vector2(40.0, -10.0), DUST_LIFE, false)
	if not on_floor:
		_fall_speed = maxf(ram.velocity.y, 0.0)
	_was_on_floor = on_floor


func _on_charge_started(direction: int) -> void:
	var snout := ram.rig.snout_point()
	_spawn(DUST, snout, Vector2(direction * 30.0, -10.0), DUST_LIFE, false)
	_spawn(DUST, ram.rig.hind_foot_point(), Vector2(-direction * 60.0, -18.0), DUST_LIFE, false)


func _on_hit_wall() -> void:
	var direction := float(ram.charge_direction)
	var impact := ram.global_position + Vector2(direction * (Ram.HALF_WIDTH + 6.0), -Ram.BACK_HEIGHT * 0.45)
	for _i in 6:
		var spread := Vector2(-direction * _rng.randf_range(40.0, 110.0), -_rng.randf_range(60.0, 160.0))
		_spawn(DEBRIS, impact + Vector2(0.0, _rng.randf_range(-10.0, 10.0)), spread, DEBRIS_LIFE, true)
	for _i in 3:
		_spawn(DUST, impact + Vector2(-direction * 4.0, _rng.randf_range(-12.0, 12.0)), Vector2(-direction * 35.0, -12.0), DUST_LIFE, false)


func _on_died() -> void:
	var center := ram.global_position + Vector2(0.0, -Ram.BACK_HEIGHT * 0.5)
	for _i in 8:
		_spawn(DUST, center + Vector2(_rng.randf_range(-16.0, 16.0), _rng.randf_range(-14.0, 14.0)),
				Vector2(_rng.randf_range(-50.0, 50.0), _rng.randf_range(-50.0, 0.0)), DUST_LIFE * 1.6, false)


func _spawn(texture: Texture2D, at: Vector2, drift: Vector2, life: float, heavy: bool) -> void:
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
	sprite.modulate = Color.WHITE
	sprite.visible = true
	sprite.reset_physics_interpolation()
	_life[slot] = life
	_age[slot] = 0.0
	_drift[slot] = drift
	_heavy[slot] = 1 if heavy else 0
