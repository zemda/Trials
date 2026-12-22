class_name RigStateCodec
extends RefCounted


const BIT_FLOOR := 1
const SHIFT_WALL := 1
const BIT_ROPE := 8
const SHIFT_HOOK := 4
const SHIFT_ABILITY := 6
const SHIFT_DIR := 9
const DIR_MASK := 127
const HOOK_OFFSET := Vector2(0.0, -13.0)
## slower along the rope it only swings (px/s)
const CLIMBING := 45.0

static var _no_line := PackedVector2Array()


static func pack_player(player: Player) -> int:
	var bits := BIT_FLOOR if player.is_on_floor() else 0
	if player.is_on_wall_only():
		var wall := -signf(player.get_wall_normal().x)
		if wall < 0.0:
			bits |= 1 << SHIFT_WALL
		elif wall > 0.0:
			bits |= 2 << SHIFT_WALL
	var dir := Vector2.UP
	var has_dir := false
	if player.is_attached_to_rope:
		bits |= BIT_ROPE
		var rope := PlayerSense.held_rope(player)
		if rope != null:
			dir = PlayerSense.up_along_rope(rope, Rope.hands_of(player))
			has_dir = true
	var hook_node := player.get_node_or_null("GrapplingHook") as Node2D
	if hook_node != null:
		var hook_aim := hook_node.get_node_or_null("Aim")
		if hook_node.is_hooked():
			bits |= MotionInput.Hook.ATTACHED << SHIFT_HOOK
			if not has_dir:
				var line: PackedVector2Array = hook_node.get_rope_points()
				if line.size() >= 2 and line[1] != hook_node.global_position:
					dir = (line[1] - hook_node.global_position).normalized()
					has_dir = true
		elif hook_aim != null and hook_aim.is_flying():
			bits |= MotionInput.Hook.FLYING << SHIFT_HOOK
			if not has_dir:
				var anchor: Node2D = hook_node.get_anchor()
				if anchor != null and anchor.global_position != hook_node.global_position:
					dir = (anchor.global_position - hook_node.global_position).normalized()
					has_dir = true
	if player.fsm != null and player.fsm.current_state != null:
		var ab := PlayerSense.ABILITIES.find(player.fsm.current_state.state_name)
		if ab >= 0:
			bits |= (ab + 1) << SHIFT_ABILITY
	if has_dir:
		var angle := roundi(fposmod(dir.angle(), TAU) / TAU * 128.0) & DIR_MASK
		bits |= angle << SHIFT_DIR
	return bits


## the same pose seen in a mirror: walls swap sides and the direction flips across the vertical
static func mirrored(packed: int) -> int:
	var wall := (packed >> SHIFT_WALL) & 3
	if wall != 0:
		packed = (packed & ~(3 << SHIFT_WALL)) | ((3 - wall) << SHIFT_WALL)
	var mirrored_dir := Vector2(-decode_dir(packed).x, decode_dir(packed).y)
	return pointing(packed, mirrored_dir)


static func pointing(packed: int, dir: Vector2) -> int:
	var angle := roundi(fposmod(dir.angle(), TAU) / TAU * 128.0) & DIR_MASK
	return (packed & ~(DIR_MASK << SHIFT_DIR)) | (angle << SHIFT_DIR)


static func decode_dir(packed: int) -> Vector2:
	var angle := float((packed >> SHIFT_DIR) & DIR_MASK) / 128.0 * TAU
	return Vector2.from_angle(angle)


static func ability_of(packed: int) -> StringName:
	var code := (packed >> SHIFT_ABILITY) & 7
	return PlayerSense.ABILITIES[code - 1] if code > 0 and code <= PlayerSense.ABILITIES.size() else &""


static func apply(into: MotionInput, packed: int, pos: Vector2, flip_h: bool, delta: float,
		fresh: bool, last_pos: Vector2, last_vel: Vector2, line := _no_line) -> void:
	var velocity := Vector2.ZERO if fresh else (pos - last_pos) / delta
	into.tick += 1
	into.position = pos
	into.velocity = velocity
	into.acceleration = Vector2.ZERO if fresh else (velocity - last_vel) / delta
	into.on_floor = (packed & BIT_FLOOR) != 0
	var wall_code := (packed >> SHIFT_WALL) & 3
	into.wall = -1.0 if wall_code == 1 else (1.0 if wall_code == 2 else 0.0)
	var facing := -1.0 if flip_h else 1.0
	into.steer = facing
	into.ability = ability_of(packed)
	into.on_rope = (packed & BIT_ROPE) != 0
	into.hook = ((packed >> SHIFT_HOOK) & 3) as MotionInput.Hook
	var dir := decode_dir(packed)
	if line.size() >= 2:
		var seg := line[1] - line[0]
		if seg != Vector2.ZERO:
			dir = seg.normalized()
	into.rope_grip = pos + Vector2(0.0, -18.0)
	into.rope_up = dir if into.on_rope else Vector2.UP
	var climb := velocity.dot(dir)
	into.climbed = climb * delta if into.on_rope and absf(climb) > CLIMBING else 0.0
	into.hook_from = line[0] if line.size() >= 2 else pos + HOOK_OFFSET
	into.hook_to = line[1] if line.size() >= 2 else into.hook_from + dir * 32.0
	if into.on_rope:
		into.hold_straight(into.rope_grip, into.rope_grip + dir * 32.0)
	elif line.size() >= 2:
		into.line = line
	else:
		into.hold_straight(into.hook_from, into.hook_to)
	into.dead = false
	into.aim = into.hook_to if into.hook != MotionInput.Hook.NONE else pos + Vector2(facing * 48.0, -14.0)
