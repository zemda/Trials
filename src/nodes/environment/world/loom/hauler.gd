@abstract class_name Hauler
extends Node2D
## what can move him in his hauled state


func _exit_tree() -> void:
	if is_pulling():
		GameManager.get_player().fsm.change_state_to_default()


@abstract func is_pulling() -> bool


## his velocity in the next tick, once a tick
@abstract func pull(delta: float) -> Vector2


## he is out of it, whatever the reason
@abstract func let_go() -> void


func can_haul(player: Player) -> bool:
	return not player.is_dead and not player.is_carried and player.fsm.current_state.state_name != &"HAULED"


func haul(player: Player) -> void:
	player.hook.cleanup_current_hook()
	player.fsm.get_node(^"state_hauled").hauler = self
	player.fsm.change_state_to(player.fsm.states["HAULED"])
