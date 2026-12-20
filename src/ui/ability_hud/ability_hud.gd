class_name AbilityHud
extends CanvasLayer

const ICONS := {
	PlayerAbilities.Ability.DASH: preload("res://assets/sprites/ui/abilities/icon_dash.svg"),
	PlayerAbilities.Ability.GLIDE: preload("res://assets/sprites/ui/abilities/icon_glide.svg"),
	PlayerAbilities.Ability.SLAM: preload("res://assets/sprites/ui/abilities/icon_slam.svg"),
}
const DASH_SPENT: Texture2D = preload("res://assets/sprites/ui/abilities/icon_dash_empty.svg")
const SLOT_FRAME: StyleBox = preload("res://ui/ability_hud/slot_frame.tres")
const CARD_HOLD := 2.5
const CARD_FADE := 0.4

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
	for ability: PlayerAbilities.Ability in ICONS:
		var icon := TextureRect.new()
		icon.texture = ICONS[ability]
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var slot := PanelContainer.new()
		slot.add_theme_stylebox_override("panel", SLOT_FRAME)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(icon)
		_icons.add_child(slot)
		_slots[ability] = slot
	_card.modulate.a = 0.0
	_abilities.changed.connect(_refresh)
	_abilities.dash_charge_changed.connect(_refresh.unbind(1))
	_abilities.gained.connect(_show_card)
	_player.visibility_changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	visible = _abilities.has_any() and _player.visible
	for ability: PlayerAbilities.Ability in _slots:
		_slots[ability].visible = _abilities.has(ability)
	var dash_charged := _abilities.is_dash_charged()
	_slots[PlayerAbilities.Ability.DASH].get_child(0).texture = ICONS[PlayerAbilities.Ability.DASH] if dash_charged else DASH_SPENT


func _show_card(ability: PlayerAbilities.Ability) -> void:
	_title.text = PlayerAbilities.display_name(ability).to_upper()
	_hint.text = hint(ability)
	if _card_tween != null:
		_card_tween.kill()
	_card.modulate.a = 1.0
	_card_tween = create_tween()
	_card_tween.tween_interval(CARD_HOLD)
	_card_tween.tween_property(_card, "modulate:a", 0.0, CARD_FADE)


static func hint(ability: PlayerAbilities.Ability) -> String:
	match ability:
		PlayerAbilities.Ability.DASH:
			return "press %s, hold a direction to aim" % AbilityInputs.label(AbilityInputs.DASH)
		PlayerAbilities.Ability.GLIDE:
			return "hold %s while falling" % AbilityInputs.label(&"move_up")
		_:
			return "press %s in the air" % AbilityInputs.label(AbilityInputs.SLAM)
