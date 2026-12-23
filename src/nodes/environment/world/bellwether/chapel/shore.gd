class_name ChapelShore
extends TileMapLayer

const FAR := 220.0
const COMES := 0.7

var _share := -1.0


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(FloorEdge.MOVED_TILES)
	reset()


func come() -> void:
	_share = 0.0


func reset() -> void:
	_share = -1.0
	hide()
	collision_enabled = false


func _physics_process(delta: float) -> void:
	if _share < 0.0 or _share >= 1.0:
		return
	show()
	_share = minf(_share + delta / COMES, 1.0)
	position.x = FAR * pow(1.0 - _share, 2.0)
	collision_enabled = _share == 1.0
