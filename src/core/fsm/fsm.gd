class_name FSM
extends Node

@export_node_path("FSMState") var default_state_path: NodePath
@export_range(1, 100) var history_buffer_size: int = 10
## off when the host calls step() from its own tick
@export var steps_itself: bool = true:
	set(value):
		steps_itself = value
		set_physics_process(value)

## the rig reads its body first so a mode never poses from last tick's input
@export var transition_first: bool = false

var host: Node : set = set_host
var current_state: FSMState : set = change_state
var state_history: Array[FSMState]
## indexed by state_index, a state that left leaves its slot empty so the other indices hold
var state_list: Array[FSMState]
var states: Dictionary = {"NONE" = -1, "LAST" = -2}
var default_state: FSMState


func _ready() -> void:
	set_physics_process(steps_itself)
	for child in get_children():
		if child is FSMState:
			add_state(child)
	if not default_state_path.is_empty():
		default_state = get_node(default_state_path) as FSMState
	if default_state == null and not state_list.is_empty():
		default_state = state_list[0]


func set_host(n: Node) -> void:
	host = n
	if host:
		for state in state_list:
			if state:
				state.host = host
		change_state_to_default()


func add_state(state: FSMState) -> void:
	state.transition_to.connect(change_state_to)
	state.transition_to_default.connect(change_state_to_default)
	state.transition_to_last.connect(change_state_to_last)
	state.state_exiting_tree.connect(remove_state)
	state.states = states

	var state_index := state_list.find(null)
	if state_index < 0:
		state_index = state_list.size()
		state_list.append(state)
	else:
		state_list[state_index] = state

	state.state_name = _get_trimmed_name(state.name)
	state.state_index = state_index
	states[state.state_name] = state_index

	if host:
		state.host = host


func remove_state(state: FSMState) -> void:
	if state.state_index >= state_list.size() or state_list[state.state_index] != state:
		return
	state.transition_to.disconnect(change_state_to)
	state.transition_to_default.disconnect(change_state_to_default)
	state.transition_to_last.disconnect(change_state_to_last)
	state.state_exiting_tree.disconnect(remove_state)

	states.erase(state.state_name)
	state_list[state.state_index] = null
	state.host = null


func change_state_to(index: int) -> void:
	if index < 0 or index >= state_list.size() or state_list[index] == null:
		push_error("FSM %s has no state %d" % [get_path(), index])
		return
	change_state(state_list[index])


func change_state_to_default() -> void:
	change_state(default_state)


func change_state_to_last() -> void:
	if not state_history.is_empty():
		change_state(state_history.back())
	else:
		change_state_to_default()


func change_state(new_state: FSMState) -> void:
	if new_state == null:
		push_error("FSM %s was asked to enter no state" % get_path())
		return
	var old_state: FSMState = current_state
	if old_state:
		_track_state(old_state)
		old_state.exit()
	current_state = new_state

	current_state.enter()


func previous_state() -> FSMState:
	return null if state_history.is_empty() else state_history.back()


func step(delta: float) -> void:
	if host == null or current_state == null:
		return
	if transition_first:
		_transition()
	if current_state.state_active:
		current_state.update(delta)
	if not transition_first:
		_transition()


func _transition() -> void:
	if not current_state.is_busy():
		current_state.handle_transition()


func _physics_process(delta: float) -> void:
	step(delta)


func _track_state(state: FSMState) -> void:
	if state_history.size() == history_buffer_size:
		state_history.remove_at(0)
	state_history.append(state)


func _get_trimmed_name(state_name: String) -> StringName:
	return state_name.substr(state_name.find("_") + 1).to_upper() as StringName
