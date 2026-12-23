extends Node2D

## px it splashes over its face
const SPLASH := 16.0
## px the vapour stands over it
const VAPOUR := 72.0
const ACID_Z := 3
const BEHIND_ROCK := -1
const STIFF := 60.0
const LOSS := 7.0
## s between two twitches towards where the next beat drives it
const TWITCH_EVERY := 1.6
const TWITCH := 9.0

var _lean := 1.0
var _swing := 0.0
var _rest := 0.0

@onready var _lake: Lake = get_parent()
@onready var _weed: ColorRect = $Weed
@onready var _acid: ColorRect = $Acid


func _ready() -> void:
	_lean = _way()
	var extent := _lake.size * Lake.TILE
	for part: Array in [[_weed, VAPOUR], [_acid, SPLASH]]:
		var rect: ColorRect = part[0]
		rect.size = Vector2(extent.x, extent.y + float(part[1]))
		rect.position = Vector2(-extent.x / 2.0, extent.y / 2.0 - rect.size.y)
		rect.set_instance_shader_parameter(&"extent", rect.size)
		rect.set_instance_shader_parameter(&"deep", extent.y)
	_lake.get_node(^"Sight").connect(&"screen_exited", set_process.bind(false))
	set_process(false)


func _process(delta: float) -> void:
	var step := minf(delta, 0.03)
	_swing += (STIFF * (_way() - _lean) - LOSS * _swing) * step
	_lean += _swing * step
	_rest += step
	if _rest > TWITCH_EVERY and _way() != 0.0 and _lake.lies_still():
		_rest = 0.0
		_swing += TWITCH * _way()
		_lake.tugged.emit(_way())
	_weed.set_instance_shader_parameter(&"lean", _lean)


func _draw() -> void:
	# it trembles while it hangs there, and is upside down until it is halfway down
	var shake := 2.0 if is_equal_approx(_lake.under, -1.0) and Engine.get_physics_frames() % 4 < 2 else 0.0
	position = Vector2(shake, -_lake.size.y * Lake.TILE / 2.0)
	scale.y = -1.0 if _lake.under < 0.0 else 1.0
	var falls := 1.0 - absf(_lake.under)
	_acid.z_index = ACID_Z if _lake.under > 0.99 else BEHIND_ROCK
	_weed.set_instance_shader_parameter(&"falls", falls)
	_acid.set_instance_shader_parameter(&"falls", falls)
	_acid.set_instance_shader_parameter(&"drift", _lake.drift)
	_acid.set_instance_shader_parameter(&"swell", minf(absf(_lake.current) / 10.0, 1.0))
	set_process(_way() != 0.0)


## where the next beat drives it, a lake that never runs has weed that stands
func _way() -> float:
	return _lake.next * signf(_lake.flow)
