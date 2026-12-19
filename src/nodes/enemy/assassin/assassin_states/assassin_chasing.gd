extends EnemyChasing

const BLAST_REACH := 32.0


func _transition() -> int:
	if _close_enough():
		return states.EXPLODE
	return super._transition()


func _close_enough() -> bool:
	var vision: PlayerVision = host.vision
	if not vision.sees_player:
		return false
	var gap: Vector2 = (host.global_position - vision.player_position).abs()
	return gap.x <= BLAST_REACH and gap.y <= BLAST_REACH
