class_name AbilityHud
extends CanvasLayer

const SLOT_FRAME: StyleBox = preload("res://ui/ability_hud/slot_frame.tres")
const CARD_HOLD := 2.5
const CARD_FADE := 0.4
const BEHIND_ALPHA := 0.2
const BEHIND_FADE := 5.0
const BEHIND_ROOM := 4.0

## a page stands in its place
var covered := false:
	set(value):
		covered = value
		_refresh()

var _player: Player
var _abilities: PlayerAbilities
var _slots := {}
var _card_tween: Tween

@onready var _icons: HBoxContainer = $Icons
@onready var _card: Control = $Card
@onready var _title: Label = $Card/Title
@onready var _hint: Label = $Card/Hint


func _ready() -> void:
	_player = get_parent()
	_abilities = _player.get_node("Abilities")
	for def in AbilityCatalog.main().defs:
		var icon := TextureRect.new()
		icon.texture = def.icon
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var slot := PanelContainer.new()
		slot.add_theme_stylebox_override("panel", SLOT_FRAME)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon)
		_icons.add_child(slot)
		_slots[def.id] = slot
	_card.modulate.a = 0.0
	_abilities.changed.connect(_refresh)
	_abilities.dash_charge_changed.connect(_refresh.unbind(1))
	_abilities.gained.connect(_show_card)
	_player.visibility_changed.connect(_refresh)
	_refresh()


func _process(delta: float) -> void:
	var goal := BEHIND_ALPHA if visible and _is_he_behind() else 1.0
	_icons.modulate.a = move_toward(_icons.modulate.a, goal, BEHIND_FADE * delta)


func _is_he_behind() -> bool:
	var body := (_player.get_viewport().get_canvas_transform() * _player.body_rect()).grow(BEHIND_ROOM)
	return _slots.values().any(func(slot: Control) -> bool: return slot.visible and slot.get_global_rect().intersects(body))


func _refresh() -> void:
	visible = _abilities.has_any() and _player.visible and not covered
	for def in AbilityCatalog.main().defs:
		var slot: PanelContainer = _slots[def.id]
		slot.visible = _abilities.has(def.id)
		var spent := def.spent_icon != null and not _abilities.is_charged(def.id)
		slot.get_child(0).texture = def.spent_icon if spent else def.icon


func _show_card(def: AbilityDef) -> void:
	_title.text = def.title.to_upper()
	_hint.text = def.hint % AbilityInputs.label(def.action)
	if _card_tween != null:
		_card_tween.kill()
	_card.modulate.a = 1.0
	_card_tween = create_tween()
	_card_tween.tween_interval(CARD_HOLD)
	_card_tween.tween_property(_card, "modulate:a", 0.0, CARD_FADE)
