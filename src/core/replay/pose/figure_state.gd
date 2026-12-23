class_name FigureState
extends RefCounted

const STEERS := 16
const LEANS_ON := 18
const WARDS := 20
const LOOKS := 21
const CLIMBS := 25
const GRIP_CHANGED := 26
const TIGHT := 27

const FISTS := 18.0
const SIDES: Array[float] = [0.0, -1.0, 1.0, 0.0]
const HEAD := Vector2(0.0, -25.0)
const WAYS := 16


static func of(player: Player) -> int:
	var against := -player.get_wall_normal().x if player.is_on_floor() and player.is_on_wall() else 0.0
	var way := player.camera.mouse_world() - player.global_position - HEAD
	var bits := RigStateCodec.pack_player(player)
	var rope := PlayerSense.held_rope(player) if player.is_attached_to_rope else null
	var hauler := Hauler.of(player)
	var hauled := hauler != null and hauler.comes_from().is_finite()
	if rope != null:
		bits = RigStateCodec.pointing(bits, PlayerSense.up_along_rope(rope, Climbable.hands_of(player), FISTS))
	elif hauled:
		bits = RigStateCodec.pointing(bits, hauler.comes_from() - Climbable.hands_of(player))
	return bits \
			| _side(Input.get_axis(&"move_left", &"move_right")) << STEERS \
			| _side(against) << LEANS_ON \
			| int(player.ward.is_up()) << WARDS \
			| posmod(roundi(way.angle() / TAU * WAYS), WAYS) << LOOKS \
			| int(rope != null and rope.is_climbed()) << CLIMBS \
			| int(player.rope_changed_at == Engine.get_physics_frames()) << GRIP_CHANGED \
			| int(hauled or rope != null and rope.is_tight()) << TIGHT


static func apply(into: MotionInput, state: int, place: Vector2) -> void:
	into.steer = SIDES[(state >> STEERS) & 3]
	var leans := SIDES[(state >> LEANS_ON) & 3]
	into.wall_face = NAN
	if leans != 0.0:
		into.wall = leans
		into.wall_face = place.x + leans * RigBody.HALF_WIDTH
	into.warding = (state >> WARDS) & 1 != 0
	into.aim = place + HEAD + Vector2.from_angle((state >> LOOKS) * TAU / WAYS) * 48.0
	into.tight = has(state, TIGHT)
	if into.tight:
		into.rope_up = RigStateCodec.decode_dir(state)
	elif not into.on_rope:
		return
	if not has(state, CLIMBS):
		into.climbed = 0.0
	into.rope_grip = place + Vector2(0.0, -Climbable.GRIP_HEIGHT)
	into.hold_straight(into.rope_grip, into.rope_grip + into.rope_up * 32.0)


static func has(state: int, bit: int) -> bool:
	return (state >> bit) & 1 != 0


static func _side(direction: float) -> int:
	return 0 if direction == 0.0 else 1 if direction < 0.0 else 2
