class_name LightsOut
extends StageCut
## Where there is no curtain the light goes out.

@export var goes_out_in := 0.14
@export var comes_back_in := 0.55

@onready var _sound: AudioStreamPlayer = $Sound

var _dark := 0.0
var _wants := 0.0
var _before := 0.0


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func fall() -> void:
	_wants = 1.0
	_sound.play()
	fell.emit()


func rise() -> void:
	_wants = 0.0


func open() -> void:
	_be(0.0)


func close() -> void:
	_be(1.0)


func is_closed() -> bool:
	return _dark >= 1.0


func _physics_process(delta: float) -> void:
	_before = _dark
	_dark = move_toward(_dark, _wants, delta / (goes_out_in if _wants > _dark else comes_back_in))
	if _before < 1.0 and _dark >= 1.0:
		landed.emit()


func _process(_delta: float) -> void:
	visible = _dark > 0.0 or _before > 0.0
	if visible:
		queue_redraw()


func _draw() -> void:
	var dark := lerpf(_before, _dark, Engine.get_physics_interpolation_fraction())
	draw_rect(DepthPlane.view_rect(get_viewport()).grow(8.0), Color(0.0, 0.0, 0.0, smoothstep(0.0, 1.0, dark)))


func _be(dark: float) -> void:
	_dark = dark
	_wants = dark
	_before = dark
	# a sleeping room gets no _process, its last black would stay on the screen
	visible = dark > 0.0
	queue_redraw()
