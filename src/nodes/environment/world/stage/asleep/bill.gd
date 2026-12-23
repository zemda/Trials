class_name Bill
extends Node2D

signal lit

const PICTURE := "res://assets/sprites/bills/%s.svg"

const WARMS := 0.6

var is_done := false
var power := 0.0

var _since := -1.0

@onready var _glow: CanvasItem = $Glow
@onready var _pool: CanvasItem = $Pool


func reset() -> void:
	power = 0.0
	_since = -1.0
	_glow.modulate.a = 0.0
	_pool.modulate.a = 0.0


func announce(level: LevelInfo) -> void:
	is_done = GameManager.get_best_time_for_level(level.path) > 0.0
	$Turned.visible = not is_done
	$Frame.visible = is_done
	$Picture.visible = is_done
	var picture := PICTURE % level.path.get_base_dir().get_file()
	if is_done and ResourceLoader.exists(picture):
		$Picture.texture = load(picture)


## what hangs there, its back while the level is not done
func painted() -> Texture2D:
	return $Picture.texture if is_done else $Turned.texture


func light() -> void:
	if is_done and _since < 0.0:
		_since = 0.0
		lit.emit()


## whether its light has changed
func warm(delta: float) -> bool:
	if _since < 0.0 or _since >= WARMS:
		return false
	_since = minf(_since + delta, WARMS)
	power = _brightness(_since / WARMS)
	_glow.modulate.a = power
	_pool.modulate.a = power
	return true


## catches, sinks back and then burns
static func _brightness(on: float) -> float:
	return smoothstep(0.0, 0.12, on) - 0.75 * smoothstep(0.14, 0.24, on) + 0.75 * smoothstep(0.34, 1.0, on)
