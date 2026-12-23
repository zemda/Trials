class_name LoomLeg
extends Sprite2D
## Once he walks on the finished picture the shadow of her leg falls over it, and the cloth gives where she sets it down.

## px from where it stands to where it comes from
@export var from := Vector2(150.0, -210.0)
## seconds until it comes, and that it stands there
@export var waits := 1.0
@export var stays := 1.5
## strength of the ring under it
@export var weight := 5.5

var _time := 0.0
var _is_down := false
var _stand := Vector2.ZERO
var _way := RigSpring.new(1.15, 0.9)
var _cloth: LoomCloth

@onready var _give: LoomGive = $"../Give"


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	_cloth = get_parent()
	_stand = position
	_cloth.strip_done.connect(_on_strip_done)
	reset()


func reset() -> void:
	_time = 0.0
	_is_down = false
	_way.snap(0.0)
	_come(0.0)
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	if _time > 0.0 or _cloth.his_level() == _cloth.ways.size():
		_time += delta
	_come(_way.step(float(_time > waits and _time < waits + stays), delta))
	if not _is_down and _way.value > 0.97:
		_is_down = true
		($Cue as SoundCue).say(&"leg_down")
		_give.ring(_stand - _cloth.corner(), weight)
	if _time > waits + stays and _way.value < 0.01:
		reset()


func _on_strip_done(index: int) -> void:
	if index == _cloth.ways.size() - 1 and _cloth.is_visited:
		set_physics_process(true)


## 0 is away, the nearer it is the darker it falls
func _come(share: float) -> void:
	visible = share > 0.0
	position = _stand + from * (1.0 - share)
	rotation = 0.22 * (1.0 - share)
	modulate.a = share
