extends WeaverState
## a leg follows him, then its tip stands white over the spot until the clack

const RAY := 480.0

## a thread he stands on is ground too
@export_flags_2d_physics var ground := 65

var _clack := 0
var _white := false
var _last: WeaverLeg
var _ray := PhysicsRayQueryParameters2D.new()


func _enter() -> void:
	_white = false
	_clack = weaver.beat.count + (1 if weaver.stabs_on(weaver.beat.count + 1) else 2)
	_ray.collision_mask = ground
	var his := _under_him(0.0)
	weaver.striker = weaver.nearest_leg(his, _last)
	_last = weaver.striker


func update(delta: float) -> void:
	weaver.rise(delta)
	var leg := weaver.striker
	var left := weaver.beat.until(_clack)
	if not _white:
		_white = left <= weaver.warning or weaver.threw
		# he is thrown beside the spot, it stays there
		if not weaver.threw:
			# the second of two is for where he runs to
			weaver.spot = _under_him(weaver.warning * 0.7 if weaver.stabs_on(_clack - 1) else 0.0)
		if _white:
			weaver.blow.threaten(weaver.spot)
	var waits_at := weaver.spot - Vector2(0.0, weaver.over * Weaver.TILE)
	leg.glow = 1.0 if _white else 0.0
	leg.raised = weaver.hides(waits_at)
	leg.reach(waits_at, 6.0 if _white else 3.4, 0.85)


func _exit() -> void:
	weaver.striker.glow = 0.0
	weaver.striker.go_home()


func _transition() -> int:
	return states.STRIKES if weaver.beat.count >= _clack else states.NONE


## the ground under him, or under where he will be
func _under_him(ahead: float) -> Vector2:
	var player := GameManager.get_player()
	var from := player.body_rect().get_center()
	var there := from + Vector2(player.velocity.x * ahead, 0.0)
	var hit := _ground_at(there)
	if ahead > 0.0 and hit.y > _ground_at(from).y + Weaver.TILE:
		hit = _ground_at(from)
	return weaver.to_local(hit)


func _ground_at(from: Vector2) -> Vector2:
	_ray.from = from
	_ray.to = from + Vector2(0.0, RAY)
	var hit := weaver.get_world_2d().direct_space_state.intersect_ray(_ray)
	return Vector2(from.x, weaver.global_position.y if hit.is_empty() else (hit.position as Vector2).y)
