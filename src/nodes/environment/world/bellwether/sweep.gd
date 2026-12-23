@tool
class_name Sweep
extends Node2D

const HEARD := 900.0
# behind the house he is in
const BEHIND_Z := -3
# px, iron is narrower than this, and one cage if it is not higher than that
const IRON := 32.0
const CAGE := 64.0
# a stem is narrower than this, a tree higher than that
const STEM := 48.0
const TREE := 300.0
const LOOKS: Dictionary[StringName, PackedScene] = {
	&"gibbet": preload("iron/gibbet_look.tscn"),
	&"hooks": preload("iron/hooks_look.tscn"),
	&"hedge": preload("wood/hedge_look.tscn"),
	&"tree": preload("wood/tree_look.tscn"),
	&"thicket": preload("wood/thicket_look.tscn"),
}

@export var size := Vector2(24, 48):
	set(value):
		size = value
		_fit()
## px of chain it hangs on, only seen
@export var chain := 256.0:
	set(value):
		chain = value
		_fit()
## how it is seen, its shape says it without one
@export var look: PackedScene

var seen: SweepLook
# it only passes by
var harmless := false

var _in_row: InRow


func _ready() -> void:
	var node := get_parent()
	while node != null and not node is InRow:
		node = node.get_parent()
	_in_row = node as InRow
	set_physics_process(not Engine.is_editor_hint())
	if visible:
		seen = (look if look != null else _by_shape()).instantiate()
		seen.in_row = _in_row
		_fit()
		add_child(seen)
	if not Engine.is_editor_hint():
		var sound := SoundLoop.new()
		sound.key = &"sweep"
		sound.reach = HEARD
		sound.position = Vector2(size.x, -size.y) * 0.5
		add_child(sound)


func _physics_process(_delta: float) -> void:
	var player := GameManager.get_player()
	var out_of_reach := harmless or HouseInside.shelters_him()
	z_index = BEHIND_Z if out_of_reach else 0
	if out_of_reach or player == null or player.is_dead or (_in_row != null and _in_row.row != HouseRows.row):
		return
	if player.body_rect().intersects(Rect2(global_position - Vector2(0.0, size.y), size)):
		player.die()


func _fit() -> void:
	if seen != null:
		seen.fit(size, chain)


func _by_shape() -> PackedScene:
	if size.x < IRON:
		return LOOKS[&"gibbet"] if size.y <= CAGE else LOOKS[&"hooks"]
	if size.x < STEM:
		return LOOKS[&"hedge"]
	return LOOKS[&"tree"] if size.y > TREE and size.y > size.x else LOOKS[&"thicket"]
