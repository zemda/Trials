class_name KeybindPanel
extends SettingsPanel

const SLOT_WIDTH := 48.0
const SLOTS := 3
const ASKING := "Press a key..."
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

# only the first panel sees the InputMap before saved keys are applied
static var _default_bindings := {}

var _action_to_change := ""
var _button_to_change: Button = null
var _binding_index_to_change := -1
var _original_button_text := ""

@onready var _table: GridContainer = $Layout/Scroll/Table
@onready var _hint: Label = $Layout/Hint
@onready var _hint_text := _hint.text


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
		if not _default_bindings.has(action):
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
		index = events.size()
	else:
		InputMap.action_erase_events(action)
		for i in events.size():
			InputMap.action_add_event(action, event if i == index else events[i])
	_rebuild_rows(action, index)


func clear_slot(action: String, index: int) -> void:
	var events := InputMap.action_get_events(action)
	if index < 0 or index >= events.size():
		return
	InputMap.action_erase_event(action, events[index])
	_rebuild_rows(action, index)


func _cancel_change() -> void:
	if _button_to_change != null:
		_button_to_change.text = _original_button_text
		_button_to_change = null
	_action_to_change = ""
	_binding_index_to_change = -1
	_say(_hint_text, &"PageHint")


func _say(words: String, look: StringName) -> void:
	_hint.text = words
	_hint.theme_type_variation = look


func _rebuild_rows(focus_action := "", focus_index := 0) -> void:
	for child in _table.get_children():
		_table.remove_child(child)
		child.queue_free()
	for action: String in action_names():
		var events := InputMap.action_get_events(action)
		var title := FocusMarkedLabel.new()
		title.label = action_names()[action]
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.text_overrun_behavior = TextServer.OVERRUN_TRIM_CHAR
		_table.add_child(title)
		for i in SLOTS:
			var slot := _make_slot(action, events[i] if i < events.size() else null, i)
			title.add_widget(slot)
			_table.add_child(slot)
			slot.custom_minimum_size.x = minf(slot.get_minimum_size().x, SLOT_WIDTH)
			slot.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			if action == focus_action and i == focus_index:
				slot.grab_focus.call_deferred()


func _make_slot(action: String, event: InputEvent, index: int) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"KeySlot" if event != null else &"EmptyKeySlot"
	button.text = InputBinding.label(event) if event != null else "-"
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.pressed.connect(_on_slot_pressed.bind(action, button, index))
	button.gui_input.connect(_on_slot_input.bind(action, index))
	return button


func _on_slot_input(event: InputEvent, action: String, index: int) -> void:
	if event is InputEventKey and event.pressed and not is_capturing() and event.keycode in [KEY_DELETE, KEY_BACKSPACE]:
		get_viewport().set_input_as_handled()
		clear_slot(action, index)


func _on_slot_pressed(action: String, button: Button, index: int) -> void:
	var same := _action_to_change == action and _binding_index_to_change == index
	_cancel_change()
	if same:
		return
	_action_to_change = action
	_button_to_change = button
	_binding_index_to_change = index
	_original_button_text = button.text
	button.text = "..."
	_say(ASKING, &"PageText")
