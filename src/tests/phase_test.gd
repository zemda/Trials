class_name PhaseTest
extends TrialsTest
## A flat floor with phase blocks high above Level01, so the real player jumps against them.

const LEVEL := "res://levels/level01/Level01.tscn"
const ORIGIN := Vector2(0.0, -7000.0)

var level: Node
var controller: PhaseController
var swaps: Array[int] = []
var jumps := [0]


func stage(blocks: Array = [], floor_length := 1200.0, start_group := 0) -> void:
	level = await load_level(LEVEL)
	swaps.clear()
	jumps[0] = 0
	_floor(floor_length)
	add_block(0, Vector2i(500, -40), Vector2i(1, 1))
	for entry in blocks:
		add_block(entry[0], Vector2i(entry[1], entry[2]), Vector2i(entry[3], entry[4]))
	await physics_frames(3)
	for node in get_tree().get_nodes_in_group("phase_controller"):
		if not node.is_queued_for_deletion():
			controller = node
	controller.start_group = start_group
	controller.set_state(start_group)
	controller.swapped.connect(func(group: int) -> void: swaps.append(group))
	player().jumped.connect(func() -> void: jumps[0] += 1)
	put_player(Vector2.ZERO)
	await physics_frames(10)


func add_block(group: int, cell: Vector2i, cells: Vector2i) -> PhaseBlock:
	var block := PhaseBlock.new()
	block.group = group
	block.cells = cells
	level.add_child(block)
	block.global_position = ORIGIN + Vector2(cell) * TILE_SIZE + Vector2(cells) * TILE_SIZE * 0.5
	return block


func put_player(offset: Vector2) -> void:
	player().global_position = ORIGIN + offset
	player().velocity = Vector2.ZERO


func jump_once(hold := 6) -> void:
	await release_inputs()
	await between_ticks()
	press("move_up")
	await physics_frames(hold)
	release("move_up")


func settle(ticks := 40) -> void:
	await release_inputs()
	await physics_frames(ticks)


func _floor(length: float) -> void:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(length, 32.0)
	shape.shape = rectangle
	body.add_child(shape)
	level.add_child(body)
	body.global_position = ORIGIN + Vector2(0.0, 16.0)
