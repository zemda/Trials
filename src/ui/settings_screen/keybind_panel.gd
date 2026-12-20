class_name KeybindPanel
extends SettingsPanel

const NAME_WIDTH := 78
const COLUMNS := 2
const FIXED_NAMES := {
	"move_left": "Move left",
	"move_right": "Move right",
	"move_down": "Move down",
	"move_up": "Jump",
	"grapple": "Grapple",
	"attach_rope": "Grab rope",
	"jump_off_rope": "Leave rope",
	"climb_rope_up": "Rope up",
	"climb_rope_down": "Rope down",
	"restart_checkpoint": "Back to checkpoint",
}

var _default_bindings := {}
var _action_to_change := ""
var _button_to_change: Button = null
var _binding_index_to_change := -1
var _original_button_text := ""

@onready var _columns: HBoxContainer = $Controls2/KeybindContainer


static func action_names() -> Dictionary:
	var names := FIXED_NAMES.duplicate()
	for def in AbilityCatalog.main().defs:
		if not def.default_events.is_empty():
			names[String(def.action)] = def.title
	return names


func _ready() -> void:
	AbilityInputs.register()
	RestartInput.register()
	for action: String in action_names():
		_default_bindings[action] = InputBinding.of_action(action)
	apply_saved()
	show_saved()


func _input(event: InputEvent) -> void:
	if _action_to_change.is_empty():
		return
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton):
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.physical_keycode == KEY_ESCAPE:
		_cancel_change()
		return
	var action := _action_to_change
	var index := _binding_index_to_change
	_cancel_change()
	rebind(action, event, index)


func is_capturing() -> bool:
	return not _action_to_change.is_empty()


func apply_saved() -> void:
	for action: String in action_names():
		var bindings: Array = GameOptions.bindings(action) if GameOptions.has_bindings(action) else _default_bindings[action]
		InputMap.action_erase_events(action)
		for binding: Dictionary in bindings:
			var event := InputBinding.to_event(binding)
			if event != null:
				InputMap.action_add_event(action, event)


func show_saved() -> void:
	_cancel_change()
	_rebuild_rows()


func save() -> void:
	for action: String in action_names():
		GameOptions.set_bindings(action, InputBinding.of_action(action))


# an index of -1 adds a binding
func rebind(action: String, event: InputEvent, index: int) -> void:
	if InputBinding.from_event(event).is_empty():
		return
	var events := InputMap.action_get_events(action)
	if index < 0 or index >= events.size():
		InputMap.action_add_event(action, event)
	else:
		InputMap.action_erase_events(action)
		for i in events.size():
			InputMap.action_add_event(action, event if i == index else events[i])
	_rebuild_rows()


func _cancel_change() -> void:
	if _button_to_change != null:
		_button_to_change.text = _original_button_text
		_button_to_change.set_pressed_no_signal(false)
		_button_to_change = null
	_action_to_change = ""
	_binding_index_to_change = -1


func _rebuild_rows() -> void:
	for child in _columns.get_children():
		child.queue_free()
	var actions := action_names().keys()
	var per_column := ceili(float(actions.size()) / COLUMNS)
	for c in COLUMNS:
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", 2)
		for action: String in actions.slice(c * per_column, (c + 1) * per_column):
			column.add_child(_make_row(action))
		_columns.add_child(column)


func _make_row(action: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)

	var action_label := Label.new()
	action_label.text = action_names()[action]
	action_label.custom_minimum_size = Vector2(NAME_WIDTH, 0)
	action_label.clip_text = true
	row.add_child(action_label)

	var bindings := HBoxContainer.new()
	bindings.add_theme_constant_override("separation", 4)
	bindings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var events := InputMap.action_get_events(action)
	if events.is_empty():
		var none := Label.new()
		none.text = "-"
		bindings.add_child(none)
	for i in events.size():
		bindings.add_child(_make_binding(action, events[i], i))
	row.add_child(bindings)

	var add_button := Button.new()
	add_button.text = "+"
	add_button.tooltip_text = "Add another binding"
	add_button.pressed.connect(_on_add_pressed.bind(action))
	row.add_child(add_button)
	return row


func _make_binding(action: String, event: InputEvent, index: int) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 1)

	var button := Button.new()
	button.text = InputBinding.label(event)
	button.toggle_mode = true
	button.pressed.connect(_on_binding_pressed.bind(action, button, index))
	box.add_child(button)

	var remove := Button.new()
	remove.text = "x"
	remove.tooltip_text = "Remove binding"
	remove.pressed.connect(_on_remove_pressed.bind(action, index))
	box.add_child(remove)
	return box


func _on_binding_pressed(action: String, button: Button, index: int) -> void:
	var same := _action_to_change == action and _binding_index_to_change == index
	_cancel_change()
	if same:
		return
	_action_to_change = action
	_button_to_change = button
	_binding_index_to_change = index
	_original_button_text = button.text
	button.text = "Press any key..."


func _on_add_pressed(action: String) -> void:
	_cancel_change()
	_action_to_change = action


func _on_remove_pressed(action: String, index: int) -> void:
	var events := InputMap.action_get_events(action)
	if index >= 0 and index < events.size():
		InputMap.action_erase_event(action, events[index])
	_rebuild_rows()
