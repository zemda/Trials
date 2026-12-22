@tool
class_name Sweep
extends Node2D

const RED := Color(1.0, 0.3, 0.24)
const DARK := Color(0.3, 0.05, 0.05, 0.85)
const TOOTH := 8.0
# behind the house he is in
const BEHIND_Z := -3

@export var size := Vector2(24, 48):
	set(value):
		size = value
		queue_redraw()
## px of chain it hangs on, only seen
@export var chain := 256.0:
	set(value):
		chain = value
		queue_redraw()

var _in_row: InRow


func _ready() -> void:
	var node := get_parent()
	while node != null and not node is InRow:
		node = node.get_parent()
	_in_row = node as InRow
	set_physics_process(not Engine.is_editor_hint())


func _physics_process(_delta: float) -> void:
	var player := GameManager.get_player()
	var out_of_reach := HouseInside.shelters_him()
	z_index = BEHIND_Z if out_of_reach else 0
	if out_of_reach or player == null or player.is_dead or (_in_row != null and _in_row.row != HouseRows.row):
		return
	if player.body_rect().intersects(Rect2(global_position - Vector2(0.0, size.y), size)):
		player.die()


func _draw() -> void:
	var box := Rect2(0.0, -size.y, size.x, size.y)
	for x: float in [2.0, size.x - 2.0]:
		draw_line(Vector2(x, box.position.y), Vector2(x, box.position.y - chain), Color(RED, 0.35), 1.0)
	draw_rect(box, DARK)
	var teeth := int(size.x / TOOTH)
	for i in teeth:
		var x := (i + 0.5) * size.x / teeth
		draw_colored_polygon(PackedVector2Array([Vector2(x - 3.0, -6.0), Vector2(x + 3.0, -6.0), Vector2(x, 0.0)]), RED)
	for i in range(1, int(size.x / TOOTH)):
		draw_line(Vector2(i * TOOTH, box.position.y), Vector2(i * TOOTH, 0.0), Color(RED, 0.35), 1.0)
	draw_rect(box.grow(-1.0), RED, false, 2.0)
