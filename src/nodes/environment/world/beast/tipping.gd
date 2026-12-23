class_name Tipping
extends BackBufferCopy
## Just before the dark the house leans over, and what lies loose falls to where down will be.

## radians it has come round when it is dark
@export var leans := 0.09
## seconds before the dark in which it leans over
@export var lasts := 0.25
## how loud the drum groans, 1 is as recorded
@export var groans := 4.0

var house: TurnedSet

var _waits := 0.0
var _way := 0.0
var _speed := 0.0

@onready var _picture: ColorRect = $Picture
@onready var _loose: CPUParticles2D = $Loose
@onready var _groan: SoundCue = $Groan


func _ready() -> void:
	top_level = true
	house.stage.knocked.connect(_on_knocked)
	house.stage.curtain.fell.connect(_on_fell)
	house.went_back.connect(_be_still)
	_be_still()


func _process(delta: float) -> void:
	_waits -= delta
	if _waits > 0.0:
		return
	if not visible:
		_begin()
	_way = minf(_way + _speed * delta, 1.0)
	var view := DepthPlane.view_rect(get_viewport()).grow(8.0)
	_picture.position = view.position
	_picture.size = view.size
	(_picture.material as ShaderMaterial).set_shader_parameter(&"lean", leans * pow(_way, 1.3))


func _on_knocked(count: int) -> void:
	if count == house.stage.knocks and not house.is_turned:
		_lean_by(house.stage.knock_every + (house.stage.curtain as LightsOut).goes_out_in)


## he clears it, no knock comes before
func _on_fell() -> void:
	if house.stage.is_cleared and house.is_turned:
		_lean_by((house.stage.curtain as LightsOut).goes_out_in)


func _lean_by(dark: float) -> void:
	_waits = maxf(dark - lasts, 0.0)
	_speed = 1.0 / minf(dark, lasts)
	_way = 0.0
	set_process(true)


func _begin() -> void:
	visible = true
	var middle := DepthPlane.view_center(get_viewport())
	_loose.global_position = middle
	_loose.restart()
	_groan.say_at(middle, &"drum", groans)


func _be_still() -> void:
	visible = false
	_loose.emitting = false
	set_process(false)
