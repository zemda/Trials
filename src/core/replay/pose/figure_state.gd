class_name FigureState
extends RefCounted
## all a figure reads from the player besides his track, RigStateCodec has the low 16 bits

const STEERS := 16
## the wall he stands against, the codec only knows those in the air
const LEANS_ON := 18
const WARDS := 20
const LOOKS := 21

const HEAD := Vector2(0.0, -25.0)
const WAYS := 16


static func of(player: Player) -> int:
	var against := -player.get_wall_normal().x if player.is_on_floor() and player.is_on_wall() else 0.0
	var way := player.camera.mouse_world() - player.global_position - HEAD
	return RigStateCodec.pack_player(player) \
			| _side(Input.get_axis(&"move_left", &"move_right")) << STEERS \
			| _side(against) << LEANS_ON \
			| int(player.ward.is_up()) << WARDS \
			| posmod(roundi(way.angle() / TAU * WAYS), WAYS) << LOOKS


static func _side(direction: float) -> int:
	return 0 if direction == 0.0 else 1 if direction < 0.0 else 2
