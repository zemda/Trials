@abstract class_name Hauler
extends Node2D
## what can move him in his hauled state

## ticks the end of the line takes from his back into his fists, they close on it then
const INTO_HAND := ArmPair.GRAB_TICKS - 1
const HAULED := &"HAULED"

var _view: RigView
var _hauled_at := 0


func _exit_tree() -> void:
	if is_pulling():
		GameManager.get_player().fsm.change_state_to_default()


@abstract func is_pulling() -> bool


## his velocity in the next tick, once a tick
@abstract func pull(delta: float) -> Vector2


## he is out of it, whatever the reason
@abstract func let_go() -> void


static func of(player: Player) -> Hauler:
	return player.fsm.current_state.hauler if player.fsm.current_state.state_name == HAULED else null


## the far end of the line he holds on to, INF where his hands are empty
func comes_from() -> Vector2:
	return Vector2.INF


## where that line passes him, as high as his grip
func passes(grip: Vector2) -> Vector2:
	return grip


func can_haul(player: Player) -> bool:
	return not player.is_dead and not player.is_carried and player.fsm.current_state.state_name != HAULED


func haul(player: Player) -> void:
	player.hook.cleanup_current_hook()
	player.fsm.get_node(^"state_hauled").hauler = self
	player.fsm.change_state_to(player.fsm.states[HAULED])
	_view = (player.get_node(^"Rig") as PlayerRig).view
	_hauled_at = Engine.get_physics_frames()


## his place in the picture, part of the way through this tick
func _place(fraction: float) -> Vector2:
	var root := _view.joint_at(RigPose.ROOT, fraction)
	return root if root.is_finite() else GameManager.get_player().global_position


## 1 once his fists have closed in
func _in_hand(fraction: float) -> float:
	return smoothstep(0.0, INTO_HAND, Engine.get_physics_frames() - 2 - _hauled_at + fraction)


## it comes from behind him, and lies over him once he has it
func _front() -> int:
	return ThreadLine.IN_FRONT if _in_hand(1.0) >= 1.0 else 0


## the near end gets from his back (px from his place) into his fists
func _near_end(fraction: float, back: Vector2) -> Vector2:
	var at := _place(fraction) + back
	var fist := _view.further_fist(comes_from(), fraction)
	return at.lerp(fist, _in_hand(fraction)) if fist.is_finite() else at
