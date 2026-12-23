class_name WeaverThrow
extends RefCounted
## Where he lands when she throws him off her: on the half of a shifting floor that has only just begun to carry.

## tiles from the middle he may land at
const WITHIN := 5.0
## from the middle of its field to where he lands when her leg stabs that middle, and what counts as that
const BESIDE := 1.5
const STABBED := 1.4
## seconds that half still has to carry, else he stays up until it has changed
const LEFT := 0.55
const LATE := 0.08
## px/s he flies up with at most, and when he came from under her
const UP := 320.0
const UP_FROM_BELOW := 260.0


## px/s, nothing while both halves carry
static func onto_the_floor(player: Player, her: Weaver, down: float) -> Vector2:
	var beat := her.beat
	if not beat.is_shifting():
		return Vector2.ZERO
	var body := player.body_rect()
	var gravity := player.get_gravity().y
	var drop := maxf(her.global_position.y - body.end.y, 1.0)
	var falls := (sqrt(down * down + 2.0 * gravity * drop) - down) / gravity
	var clack := beat.count
	while beat.until(clack + 1) < falls:
		clack += 1
	if beat.until(clack + 1) - falls < LEFT:
		clack += 1
		var highest := UP if body.get_center().y < her.box().get_center().y else UP_FROM_BELOW
		falls = beat.until(clack) + LATE
		down = maxf(drop / falls - gravity * falls * 0.5, -highest)
		falls = (sqrt(down * down + 2.0 * gravity * drop) - down) / gravity
		while beat.until(clack) > falls:
			clack -= 1
	var from := body.get_center().x
	var there := beat.nearest_that_carries(clack, from, her.global_position.x, WITHIN * Weaver.TILE)
	var stabbed := there - her.to_global(her.spot).x
	if absf(stabbed) < STABBED * Weaver.TILE:
		there += (1.0 if stabbed >= 0.0 else -1.0) * BESIDE * Weaver.TILE
	var way := there - from
	return Vector2(signf(way) * _speed_for(absf(way), falls, player.movement_data.air_resistance), down)


static func _speed_for(way: float, seconds: float, slows: float) -> float:
	if way < 0.5 * slows * seconds * seconds:
		return sqrt(2.0 * slows * way)
	return way / seconds + 0.5 * slows * seconds
