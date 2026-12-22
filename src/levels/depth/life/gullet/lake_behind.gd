class_name LakeBehind
extends Node
## The lake on a sheet. It clings for a second after he has turned the hall over, then it falls to the other side.

const CLINGS := 1.0
const GONE := 1.42
const LIES := 1.9
const CALM := 4.0
## px on the sheet from where it lies until it is out of the picture
const AWAY := 200.0
const SLOSH := 4.0

var _age := CALM
var _down := 1.0

@onready var _skin := (get_parent() as CanvasItem).material as ShaderMaterial
@onready var _halls := TurningHalls.of(self)


func _ready() -> void:
	if _halls != null:
		_halls.turned.connect(_on_turned)
	set_process(_halls != null)


func _process(delta: float) -> void:
	var down := -1.0 if _halls.mirror.over else 1.0
	if _age >= CALM:
		if down != _down:
			_lie(down, 0.0, 1.0)
		return
	_age += delta
	if _age < CLINGS:
		_lie(_down, 0.0, lerpf(1.0, SLOSH, _age / CLINGS))
	elif _age < GONE:
		_lie(_down, AWAY * pow((_age - CLINGS) / (GONE - CLINGS), 2.0), SLOSH)
	else:
		_lie(down, AWAY * pow(maxf(LIES - _age, 0.0) / (LIES - GONE), 1.5), lerpf(SLOSH, 1.0, smoothstep(LIES, CALM, _age)))


func _on_turned() -> void:
	if can_process():
		_age = 0.0


func _lie(down: float, ebb: float, swell: float) -> void:
	_down = down
	_skin.set_shader_parameter(&"down", down)
	_skin.set_shader_parameter(&"ebb", ebb)
	_skin.set_shader_parameter(&"swell", swell)
