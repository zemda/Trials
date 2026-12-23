class_name StoneFord
extends Node2D
## Water full of people of stone. He hops over their shoulders, and whoever comes after him takes the same way.
## Its place is the near rim, one look back from there keeps them on it.

const GROUP := &"stone_fords"

## px to the far rim
@export var width := 496.0
## px before the near rim that belong to it, a look back from further off does not count
@export var rim := 128.0
## s they stay on the rim after a look
@export var waits := 8.0
## s the first one feels for the shoulders
@export var feels := 0.9

var _shut := 0.0
var _felt := 0.0

@onready var _gaze := PlayerGaze.of(self)
@onready var _feet: SoundCue = $Feet
@onready var _dust: CPUParticles2D = $Dust
@onready var _arm: FeelingArm = $Arm
@onready var _grit: CPUParticles2D = $Grit


func _enter_tree() -> void:
	add_to_group(GROUP)
	add_to_group(StoneFigure.WALLS)
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	process_physics_priority = -25


func _physics_process(delta: float) -> void:
	var him := _gaze.eyes().x - global_position.x
	if him < -rim or him > width:
		return
	_shut = maxf(_shut - delta, 0.0)
	if _gaze.side < 0:
		_shut = waits
		_felt = 0.0
	elif _shut == 0.0 and _felt < feels and _is_somebody_there():
		if _felt == 0.0:
			_lay_hand()
		_felt += delta
		if _felt >= feels:
			_feet.say(&"crowd")
			_dust.restart()
			_arm.wanted = false


## the first of them has his hand on the edge, that is heard
func _lay_hand() -> void:
	_feet.say(&"scrape" if _arm.wanted else &"crowd")
	_arm.wanted = true
	_grit.restart()


func reset() -> void:
	_shut = 0.0
	_felt = 0.0


## what holds them on the rim
func wall_rect() -> Rect2:
	return Rect2(global_position - Vector2(0.0, StoneFigure.HEIGHT), Vector2(2.0, StoneFigure.HEIGHT)) if _felt < feels else Rect2()


## the shoulders are as good as a floor
func carries(point: Vector2) -> bool:
	return Rect2(global_position, Vector2(width, 8.0)).has_point(point)


## x of the shoulders nearest to it, so nobody is ever seen standing on air. Never past him, free ones first
func footing(figure: StoneFigure) -> float:
	var at := figure.global_position.x
	var him := _gaze.eyes().x
	var best := at
	var least := INF
	for other: StoneFigure in get_tree().get_nodes_in_group(StoneFigure.GROUP):
		var x := other.global_position.x
		if not _is_below(other) or (x - him) * (at - him) <= 0.0:
			continue
		var off := absf(x - at) + (width if _is_taken(x, figure) else 0.0)
		if off < least:
			least = off
			best = x
	return at if absf(best - at) < StoneFigure.HALF else best


func _is_below(figure: StoneFigure) -> bool:
	return absf(figure.global_position.y - StoneFigure.HEIGHT - global_position.y) < 8.0


func _is_taken(x: float, by_other_than: StoneFigure) -> bool:
	for other: StoneFigure in get_tree().get_nodes_in_group(StoneFigure.GROUP):
		if other != by_other_than and not _is_below(other) and absf(other.global_position.x - x) < StoneFigure.HALF:
			return true
	return false


func _is_somebody_there() -> bool:
	for figure: StoneFigure in get_tree().get_nodes_in_group(StoneFigure.GROUP):
		var off := global_position.x - figure.global_position.x
		if not _is_below(figure) and off > 0.0 and off < StoneFigure.HALF + 3.0:
			return true
	return false
