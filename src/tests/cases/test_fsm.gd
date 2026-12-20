extends TrialsTest


class CountingState extends FSMState:
	var updates := 0
	var leave_to := -1

	func handle_transition() -> void:
		if leave_to >= 0:
			transition_to.emit(leave_to)

	func update(_delta: float) -> void:
		updates += 1


func _machine(default_path: NodePath) -> FSM:
	var fsm := FSM.new()
	fsm.default_state_path = default_path
	for state_name in ["state_a", "state_b", "state_c"]:
		var state := CountingState.new()
		state.name = state_name
		fsm.add_child(state)
	add_child(fsm)
	fsm.set_host(self)
	return fsm


func test_a_state_leaving_keeps_the_others_reachable() -> void:
	var fsm := _machine(^"state_a")
	var gone := fsm.get_node("state_a") as FSMState
	var last := fsm.get_node("state_c") as FSMState
	fsm.remove_child(gone)
	check(not gone.state_exiting_tree.is_connected(fsm.remove_state), "the machine still listens to a state that left")
	check(not gone.transition_to.is_connected(fsm.change_state_to), "a state that left can still switch the machine")
	gone.free()
	fsm.change_state_to(fsm.states.C)
	check(fsm.current_state == last, "switching to C after A left lands on %s" % fsm.current_state.name)
	check(fsm.state_list[last.state_index] == last, "C's index points at C")
	fsm.free()


func test_a_machine_without_a_default_starts_in_its_first_state() -> void:
	var fsm := _machine(NodePath())
	check(fsm.current_state == fsm.get_node("state_a"), "it starts in %s" % fsm.current_state)
	fsm.free()


func test_a_host_can_step_the_machine_itself() -> void:
	var fsm := _machine(^"state_a")
	fsm.steps_itself = false
	var first := fsm.current_state as CountingState
	await physics_frames(3)
	check(first.updates == 0, "the machine stepped itself %d times" % first.updates)
	fsm.step(1.0 / 60.0)
	check(first.updates == 1, "one step updates the state once (%d)" % first.updates)
	check(fsm.previous_state() == null, "a fresh machine has no previous state")
	fsm.change_state_to(fsm.states.B)
	check(fsm.previous_state() == first, "the previous state is A")
	fsm.free()


func test_transition_first_updates_the_state_it_switched_to() -> void:
	var fsm := _machine(^"state_a")
	fsm.steps_itself = false
	fsm.transition_first = true
	var first := fsm.current_state as CountingState
	var second := fsm.get_node("state_b") as CountingState
	first.leave_to = fsm.states.B
	fsm.step(1.0 / 60.0)
	check(fsm.current_state == second, "the machine moved to B")
	check(first.updates == 0 and second.updates == 1, "only B was updated (%d, %d)" % [first.updates, second.updates])
	fsm.free()
