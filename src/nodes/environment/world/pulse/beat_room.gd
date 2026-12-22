class_name BeatRoom
extends Heartbeat

const ROOMS := &"beat_rooms"
const CELL := 16.0
const SPENT := 2.5

## in tiles, centred on the node. It has to hold the origin of every piece of the room
@export var size := Vector2i(30, 18)

var _level: Heartbeat


static func around(node: Node2D) -> BeatRoom:
	for room: BeatRoom in node.get_tree().get_nodes_in_group(ROOMS):
		if room.holds(node.global_position):
			return room
	return null


func _enter_tree() -> void:
	add_to_group(ROOMS)
	add_to_group(LevelManager.RESETS)


func _ready() -> void:
	# before the level's heart, so a beat finds the age it has just set
	process_physics_priority = -2
	_level = get_tree().get_first_node_in_group(GROUP) as Heartbeat
	_level.beat.connect(_hear)
	hurt.connect(_level.hurt.emit)
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	age += delta
	if age > SPENT:
		age = INF
		set_physics_process(false)


func holds(point: Vector2) -> bool:
	var halls := TurningHalls.of(self)
	if halls != null and point.y > halls.mirror_sum * 0.5:
		point.y = halls.mirror_sum - point.y
	var extent := Vector2(size) * CELL
	return Rect2(global_position - extent / 2.0, extent).has_point(point)


func _hear() -> void:
	if not holds(_player.body_rect().get_center()):
		return
	age = 0.0
	set_physics_process(true)
	beat.emit()
