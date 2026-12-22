class_name Dark
extends ViewQuad
## the light around the player goes out and comes back on, stands in for the loading screen

const SHADER := preload("res://assets/shaders/dark.gdshader")
## how far the light reaches in px: nothing is dark, only he is left, nothing is left
const LIT := 3000.0
const ALONE := 60.0
const OUT := 0.2
const CLOSE_TIME := 0.3
const OPEN_TIME := 0.5
const CHEST := Vector2(0.0, -16.0)

# the eye takes light by its order of magnitude
var _power := log(LIT):
	set(value):
		_power = value
		shader_material().set_shader_parameter(&"reach", exp(value))
## px it stays open while he waits for the next act
var alone := ALONE
var _fade: Tween


func _init(shader: Shader = SHADER) -> void:
	super(shader)
	z_index = RenderingServer.CANVAS_ITEM_Z_MAX


func _process(_delta: float) -> void:
	var is_there := GameManager.has_player() and GameManager.get_player().visible
	var middle := get_canvas_transform().affine_inverse() * (get_viewport_rect().size / 2.0)
	shader_material().set_shader_parameter(&"light_from", GameManager.get_player().global_position + CHEST if is_there else middle)


## done when nothing can be seen any more
func close() -> void:
	await _fade_to(OUT, CLOSE_TIME, Tween.EASE_IN).finished


## he alone is seen for as long as it takes
func linger(is_busy: Callable) -> void:
	_fade_to(alone, OPEN_TIME, Tween.EASE_OUT)
	while is_busy.call():
		await get_tree().physics_frame
	await _fade_to(OUT, CLOSE_TIME / 2.0, Tween.EASE_IN).finished


func open() -> void:
	_fade_to(LIT, OPEN_TIME, Tween.EASE_OUT).tween_callback(queue_free)


func _fade_to(reach: float, time: float, curve: Tween.EaseType) -> Tween:
	if _fade != null:
		_fade.kill()
	_fade = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_fade.tween_property(self, "_power", log(reach), time).set_trans(Tween.TRANS_SINE).set_ease(curve)
	return _fade
