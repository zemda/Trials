class_name TideVisual
extends Node

const CHURN_FRAMES := 4
const CATCH_FRAMES := 6
const CATCH_FPS := 13.0

@export var warn_gap: float = 160.0

var alert := 0.0
var calm := 0.0
var surge := 0.0
var catch_time := -1.0

var _material: ShaderMaterial
var _clock := 0.0
var _scroll := Vector3.ZERO
var _bubbles := Vector2.ZERO
var _crest_frame := 0.0
var _splash_frame := 0.0
var _held := false

@onready var _tide: Tide = get_parent()
@onready var catch_sprite: Sprite2D = $Catch


func setup(material: ShaderMaterial) -> void:
	_material = material


func fit(rect: ColorRect, span: Vector2, margin: float) -> void:
	var left := span.x - margin
	var right := span.y + margin
	rect.position = Vector2(left - _tide.global_position.x, -90.0)
	rect.size = Vector2(right - left, 9000.0)
	_material.set_shader_parameter("edge_offset", -rect.position.y)


func reset() -> void:
	alert = 0.0
	calm = 0.0
	_clock = 0.0
	_scroll = Vector3.ZERO
	_bubbles = Vector2.ZERO
	_crest_frame = 0.0
	_splash_frame = 0.0
	surge = 0.0
	_held = false


func show_catch(at: Vector2) -> void:
	var frame := catch_sprite.texture.get_size() / Vector2(catch_sprite.hframes, 1)
	catch_sprite.global_position = at.floor() - Vector2(frame.x * 0.5, frame.y - 1.0)
	catch_sprite.frame = 0
	catch_sprite.visible = true
	catch_time = 0.0


func _process(delta: float) -> void:
	_update_catch(delta)
	advance(delta)


func advance(delta: float) -> void:
	if not _tide.visible:
		return
	var gap := _tide.gap_to_player()
	var held := _tide.is_held()
	if _held and not held:
		surge = 1.0
	_held = held
	var near := clampf((warn_gap - gap) / maxf(warn_gap - 24.0, 1.0), 0.0, 1.0)
	alert = lerpf(near, alert, exp(-6.0 * delta))
	calm = lerpf(1.0 if held else 0.0, calm, exp(-8.0 * delta))
	surge *= exp(-5.0 * delta)
	var pace := 1.0 - calm
	_clock += delta
	_scroll += Vector3(lerpf(14.0, 34.0, alert) * pace, -lerpf(6.0, 16.0, alert) * pace, 3.0) * delta
	_bubbles += Vector2(9.0, 5.0) * delta
	_crest_frame = fmod(_crest_frame + lerpf(5.0, 12.0, alert) * pace * delta, CHURN_FRAMES)
	_splash_frame += lerpf(8.0, 13.0, alert) * delta
	_material.set_shader_parameter("clock", _clock)
	_material.set_shader_parameter("scroll", _scroll.floor())
	_material.set_shader_parameter("rise", _bubbles.floor())
	_material.set_shader_parameter("crest_frame", float(CHURN_FRAMES) if calm > 0.5 else floorf(_crest_frame))
	_material.set_shader_parameter("splash_frame", floorf(_splash_frame))
	_material.set_shader_parameter("alert", alert)
	_material.set_shader_parameter("calm", calm)
	_material.set_shader_parameter("surge", surge)
	_material.set_shader_parameter("spray_chance", clampf(lerpf(0.12, 0.6, alert) * pace + surge, 0.0, 1.0))


func _update_catch(delta: float) -> void:
	if catch_time < 0.0:
		return
	catch_time += delta
	var frame := int(catch_time * CATCH_FPS)
	if frame >= CATCH_FRAMES:
		catch_time = -1.0
		catch_sprite.visible = false
		return
	catch_sprite.frame = frame
