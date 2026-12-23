@abstract
class_name Climbable
extends Node2D

const GROUP := &"ropes"
const GRIP_HEIGHT := 15.0


static func find_in_reach(player: Player) -> Climbable:
	var nearest: Climbable = null
	var nearest_distance := INF
	for node in player.get_tree().get_nodes_in_group(GROUP):
		var rope := node as Climbable
		if rope == null or rope.is_held() or not rope.is_in_reach(player):
			continue
		var distance := rope.distance_to(hands_of(player))
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = rope
	return nearest


static func hands_of(player: Player) -> Vector2:
	return player.global_position + Vector2(0.0, -GRIP_HEIGHT)


@abstract func is_in_reach(player: Player) -> bool


@abstract func distance_to(hands: Vector2) -> float


@abstract func is_held() -> bool


func is_climbed() -> bool:
	return Input.get_axis(&"climb_rope_up", &"climb_rope_down") != 0.0


func is_tight() -> bool:
	return false


@abstract func grab(player: Player) -> void


@abstract func swing(input_axis: float, climb_axis: float, delta: float) -> Vector2


@abstract func jump_impulse(swing_velocity: Vector2) -> Vector2


@abstract func let_go() -> void


@abstract func held_length() -> float


@abstract func held_link() -> int


@abstract func point_at(link: int) -> Vector2


@abstract func corner_above() -> Vector2


@abstract func bend_points() -> PackedVector2Array
