extends Sprite2D
## her step throws it as high as him who jumps with it

signal came_down

const HEARD := 700.0
const GRAVITY := 980.0
const SWAYS := 0.16
const BOUNCE := 62.0

@export var ground: LooseGround

var _speed := 0.0
var _bounced := true
var _rest := 0.0


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	add_to_group(Chapel.LOOSE)
	_rest = position.y
	came_down.connect(SoundCue.under(self, HEARD).say.bind(&"clank"))
	reset()


func footfall() -> void:
	_speed = ground.throws
	_bounced = false
	set_physics_process(true)


func reset() -> void:
	position.y = _rest
	rotation = 0.0
	set_physics_process(false)
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	position.y -= _speed * delta - GRAVITY * delta * delta * 0.5
	_speed -= GRAVITY * delta
	rotation = 0.0 if _bounced else SWAYS * sin(TAU * _speed / ground.throws)
	if position.y < _rest:
		return
	position.y = _rest
	if _bounced:
		reset()
		return
	_bounced = true
	_speed = BOUNCE
	came_down.emit()
