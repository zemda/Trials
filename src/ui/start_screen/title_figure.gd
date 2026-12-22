extends Node2D

const LEDGE_SIZE := Vector2i(5, 1)

@onready var _rig: PlayerRig = $Rig
@onready var _ledge: TileMapLayer = $Ledge


func _ready() -> void:
	var cells: Array[Vector2i] = []
	for x in LEDGE_SIZE.x:
		for y in LEDGE_SIZE.y:
			cells.append(Vector2i(x, y))
	_ledge.set_cells_terrain_connect(cells, 0, 0)
	_rig.input.on_floor = true
	_rig.reset_pose(global_position, 1.0)


func _physics_process(delta: float) -> void:
	_rig.input.tick += 1
	_rig.step(delta)
