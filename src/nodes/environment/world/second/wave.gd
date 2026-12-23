class_name Wave
extends WreckPiece
## gains ground on its front clock and stops at the end of its line
## it hangs by its front, `size` is how far it trails behind and how wide it is, `delay` is when its front gets here

## half a picture at the zoom of the game, what the camera lags behind and two tiles
const OUT_OF_SIGHT := Vector2(545, 330)

## rears up only when its time first runs
@export var lurks := true
## there is none of it outside its front clock's area, a roof that bursts leaves the hall below alone
@export var clipped := false
## seconds of air in which it catches up from beyond the picture, 0 where it may stand in sight from the start
@export_range(0.0, 2.0) var comes_in := 0.0

var _layer := 0
## how far behind its place it starts, in px
var _behind := 0.0

@onready var _water := self as Node as Area2D
@onready var _shape: FittedShape = $Shape
@onready var _look: FittedArt = $Water


func _ready() -> void:
	_layer = _water.collision_layer
	rotation = travel.angle()
	super()
	if comes_in > 0.0 and clock != null:
		_behind = maxf(_depth() + OUT_OF_SIGHT.dot(Vector2.from_angle(rotation).abs()), 0.0)
		follow(clock.ticks)


func follow(ticks: int) -> void:
	super(ticks)
	var here := ticks > 0 or not lurks
	if clipped:
		var extent := Vector2(size) * TILE
		extent.x = clampf(_depth(), 0.0, extent.x)
		_shape.fit(extent)
		_look.fit(extent)
		here = here and extent.x > 0.0
	visible = here
	_water.collision_layer = _layer if here else 0


func carries(_body: Rect2) -> bool:
	return false


func _find_clock() -> RoomClock:
	return RoomClock.around(self, FrontClock.FRONTS)


func _distance_at(time: float) -> float:
	var reached := minf(speed * TILE * time, _length)
	if _behind == 0.0:
		return reached
	var late := 1.0 - clampf((time + delay) / comes_in, 0.0, 1.0)
	return reached - _behind * late * late


## how far its front has come into the area
func _depth() -> float:
	var area := clock.area()
	var way := Vector2.from_angle(rotation)
	return (global_position - area.get_center()).dot(way) + (area.size / 2.0).dot(way.abs())
