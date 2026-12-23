class_name AbilityVisuals
extends Node2D

const TRAIL: Texture2D = preload("res://assets/sprites/player/abilities/dash_trail.svg")
const STREAK: Texture2D = preload("res://assets/sprites/player/abilities/slam_streak.svg")
const SHOCKWAVE: Texture2D = preload("res://assets/sprites/player/abilities/slam_shockwave.svg")
const DOT: Texture2D = preload("res://dot.png")
const AFTERIMAGE_EVERY := 2
const AFTERIMAGE_FADE := 0.2
const AFTERIMAGE_TINT := Color(0.45, 0.9, 1.0, 0.6)
const RECALL_TINT := Color(0.7, 0.62, 1.0)
const BLINK_LIFT := Vector2(0.0, -14.0)
const WINDUP_SQUASH := Vector2(1.15, 0.85)
const DIVE_STRETCH := Vector2(0.85, 1.15)
const TRAIL_OFFSET := 12.0
const STREAK_OFFSET := Vector2(0.0, -16.0)
const SHOCKWAVE_TRAVEL := 40.0
const SHOCKWAVE_FADE := 0.25

var _player: Player
var _sprite: AnimatedSprite2D
var _rig: PlayerRig
var _base_scale := Vector2.ONE
var _trail := Sprite2D.new()
var _streak := Sprite2D.new()
var _dash_ticks := 0


func _ready() -> void:
	process_physics_priority = PlayerRig.AFTER_PLAYER + 1
	_player = get_parent()
	_sprite = _player.get_node("AnimatedSprite2D")
	_rig = _player.get_node_or_null("Rig") as PlayerRig
	_base_scale = _sprite.scale
	for overlay: Sprite2D in [_trail, _streak]:
		overlay.visible = false
		overlay.position = _sprite.position
		add_child(overlay)
	_trail.texture = TRAIL
	_streak.texture = STREAK
	_streak.position += STREAK_OFFSET


func _physics_process(_delta: float) -> void:
	var state: StringName = _player.fsm.current_state.state_name
	var dashing := state == &"DASH"
	_trail.visible = dashing
	_streak.visible = state == &"SLAM"
	_dash_ticks = _dash_ticks + 1 if dashing else 0
	if dashing:
		var heading := _player.velocity.normalized()
		_trail.rotation = heading.angle()
		_trail.position = _sprite.position - heading * TRAIL_OFFSET
		if _dash_ticks % AFTERIMAGE_EVERY == 1:
			_afterimage()
	var squash := Vector2.ONE
	if state == &"SLAM_WINDUP":
		squash = WINDUP_SQUASH
	elif state == &"SLAM":
		squash = DIVE_STRETCH
	if _sprite.scale != _base_scale * squash:
		_sprite.scale = _base_scale * squash


func shockwave(feet: Vector2) -> void:
	for side in [-1.0, 1.0]:
		var wave := _spawn_sprite(SHOCKWAVE, feet + Vector2(side * 8.0, -4.0))
		wave.flip_h = side < 0.0
		var tween := wave.create_tween().set_parallel()
		tween.tween_property(wave, "position:x", feet.x + side * SHOCKWAVE_TRAVEL, SHOCKWAVE_FADE).set_ease(Tween.EASE_OUT)
		tween.tween_property(wave, "modulate:a", 0.0, SHOCKWAVE_FADE)
		tween.chain().tween_callback(wave.queue_free)
	_burst(feet, Color(1.0, 0.75, 0.3), 12)
	_shake(3.0, 0.2)


func recall_blink(from: Vector2, to: Vector2) -> void:
	_burst(from + BLINK_LIFT, RECALL_TINT, 10)
	_burst(to + BLINK_LIFT, RECALL_TINT, 14)
	_shake(1.5, 0.1)


func recall_fizzle(at: Vector2) -> void:
	_burst(at + BLINK_LIFT, RECALL_TINT.darkened(0.4), 5)


func bounce(feet: Vector2) -> void:
	_burst(feet, Color(1.0, 0.85, 0.45), 8)
	_shake(2.0, 0.12)


func _afterimage() -> void:
	if _rig != null and GameOptions.rig_enabled() and _rig.body != null:
		var snap := RigSnapshot.new()
		snap.z_index = 0
		snap.z_as_relative = false
		snap.self_modulate = AFTERIMAGE_TINT
		snap.add_to_group(LevelManager.DEBRIS)
		get_tree().current_scene.add_child(snap)
		snap.set_pose(_rig.view.last_pose())
		var tween := snap.create_tween()
		tween.tween_property(snap, "self_modulate:a", 0.0, AFTERIMAGE_FADE)
		tween.tween_callback(snap.queue_free)
		return
	var ghost := _spawn_sprite(_sprite.sprite_frames.get_frame_texture(_sprite.animation, _sprite.frame), _sprite.global_position)
	ghost.flip_h = _sprite.flip_h
	ghost.scale = _sprite.scale
	ghost.modulate = AFTERIMAGE_TINT
	var tween := ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, AFTERIMAGE_FADE)
	tween.tween_callback(ghost.queue_free)


func _spawn_sprite(texture: Texture2D, at: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	sprite.add_to_group(LevelManager.DEBRIS)
	get_tree().current_scene.add_child(sprite)
	sprite.global_position = at
	return sprite


func _burst(at: Vector2, tint: Color, amount: int) -> void:
	var burst := CPUParticles2D.new()
	burst.texture = DOT
	burst.one_shot = true
	burst.emitting = true
	burst.explosiveness = 1.0
	burst.amount = amount
	burst.lifetime = 0.35
	burst.direction = Vector2.UP
	burst.spread = 75.0
	burst.initial_velocity_min = 50.0
	burst.initial_velocity_max = 130.0
	burst.gravity = Vector2(0.0, 320.0)
	burst.color = tint
	burst.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	burst.add_to_group(LevelManager.DEBRIS)
	get_tree().current_scene.add_child(burst)
	burst.global_position = at
	burst.finished.connect(burst.queue_free)


func _shake(strength: float, duration: float) -> void:
	_player.camera.shake(strength, duration)
