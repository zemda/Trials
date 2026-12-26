class_name ReplayTrack
extends Node

const GROUP := &"replay_track"
const HIDE_POS_SQ: float = 4.0
const HIDE_ROT: float = deg_to_rad(1.0)
const REACH := Vector2(640.0, 440.0)

## part of the object that moves, the parent when empty
@export var part: NodePath
## recorded even when it never changes, so a replay can show it after the live one is gone
@export var always := false
## as wide as the level, so never too far to be recorded
@export var everywhere := false

var _flip_source: Node
var _flip_resolved: bool = false


static func by_target(tree: SceneTree) -> Dictionary[Node, ReplayTrack]:
	var tracks: Dictionary[Node, ReplayTrack] = {}
	for track: ReplayTrack in tree.get_nodes_in_group(GROUP):
		var moved := track.target()
		if not tracks.has(moved):
			tracks[moved] = track
	return tracks


func _enter_tree() -> void:
	add_to_group(GROUP)


func target() -> Node2D:
	return (get_node_or_null(part) if not part.is_empty() else get_parent()) as Node2D


func make_pose() -> ReplayPose:
	return null


func is_near(point: Vector2, slack: float) -> bool:
	var away := (target().global_position - point).abs()
	return everywhere or (away.x < REACH.x + slack and away.y < REACH.y + slack)


# whether near only means within REACH of the parent
func is_near_parent() -> bool:
	return part.is_empty() and not everywhere


func is_rooted() -> bool:
	return false


func shows_floor() -> bool:
	return true


func read_pos() -> Vector2:
	return target().global_position


func read_rot() -> float:
	return target().global_rotation


func read_visible() -> bool:
	return target().visible


func read_flip() -> bool:
	var source := flip_source()
	if source is Sprite2D:
		return (source as Sprite2D).flip_h
	if source is AnimatedSprite2D:
		return (source as AnimatedSprite2D).flip_h
	var rig := target().get_node_or_null(^"Rig") as Node2D
	if rig != null:
		return rig.scale.x < 0.0
	return target().scale.x < 0.0


func flip_source() -> Node:
	if not _flip_resolved:
		_flip_resolved = true
		var node := target()
		var sprite: Node = node if node is Sprite2D or node is AnimatedSprite2D else node.get_node_or_null(^"Sprite2D")
		if sprite is Sprite2D or sprite is AnimatedSprite2D:
			_flip_source = sprite
	return _flip_source


func build_copy(copy_name: String) -> GhostVisualCopy.Result:
	var copy := GhostVisualCopy.build(target(), copy_name, flip_source(), rot_source())
	if copy != null:
		copy.flipped = read_flip()
	return copy


func rot_source() -> Node:
	return null


func ghost_hidden(pos: Vector2, rot: float) -> bool:
	return read_visible() and pos.distance_squared_to(read_pos()) <= HIDE_POS_SQ and absf(angle_difference(rot, read_rot())) <= HIDE_ROT
