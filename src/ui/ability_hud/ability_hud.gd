class_name AbilityHud
extends CanvasLayer

const GROUP := &"ability_hud"
const SLOT_FRAME: StyleBox = preload("res://ui/ability_hud/slot_frame.tres")
const CARD_HOLD := 2.5
const CARD_FADE := 0.4
## px down within which he has ground under him
const GROUND_REACH := 112.0
const BEHIND_ALPHA := 0.2
const BEHIND_FADE := 5.0
const BEHIND_ROOM := 4.0
# how bright, how much bigger, s up and s down again
const FLARE := Color(3.2, 2.6, 1.8)
const SWELLS := 1.5
const FLARES := Vector2(0.12, 0.9)

## a page stands in its place
var covered := false:
	set(value):
		covered = value
		_refresh()

## something behind it has to be seen
var dimmed := false

var _player: Player
var _abilities: PlayerAbilities
var _slots := {}
var _card_tween: Tween
var _flare_tween: Tween
var _card_of := &""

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
	set_physics_process(false)
	_abilities.changed.connect(_refresh)
	_abilities.dash_charge_changed.connect(_refresh.unbind(1))
	_abilities.gained.connect(_show_card)
	_abilities.pointed_at.connect(_flare)
	_abilities.used.connect(_on_used)
	_player.visibility_changed.connect(_refresh)
	_refresh()


func _process(delta: float) -> void:
	var goal := BEHIND_ALPHA if visible and _is_he_behind() else HudDim.LEFT if dimmed else 1.0
	_icons.modulate.a = move_toward(_icons.modulate.a, goal, BEHIND_FADE * delta)


func _physics_process(_delta: float) -> void:
	if _is_over_nothing():
		_drop_card()


func _is_over_nothing() -> bool:
	var here := _player.global_position
	var down := PhysicsRayQueryParameters2D.create(here, here + Vector2(0.0, GROUND_REACH), _player.collision_mask, [_player.get_rid()])
	return _player.get_world_2d().direct_space_state.intersect_ray(down).is_empty()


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


func _flare(def: AbilityDef) -> void:
	var slot: Control = _slots[def.id]
	if _flare_tween != null:
		_flare_tween.custom_step(FLARES.x + FLARES.y)
	slot.pivot_offset = slot.size * Vector2(0.5, 0.0)
	_flare_tween = create_tween()
	_flare_tween.tween_property(slot, ^"modulate", FLARE, FLARES.x)
	_flare_tween.parallel().tween_property(slot, ^"scale", Vector2.ONE * SWELLS, FLARES.x)
	_flare_tween.tween_property(slot, ^"modulate", Color.WHITE, FLARES.y)
	_flare_tween.parallel().tween_property(slot, ^"scale", Vector2.ONE, FLARES.y)


func _show_card(def: AbilityDef) -> void:
	_title.text = def.title.to_upper()
	_hint.text = def.hint % AbilityInputs.label(def.action)
	if _card_tween != null:
		_card_tween.kill()
	_card.modulate.a = 1.0
	_card_of = def.id
	set_physics_process(true)
	_card_tween = create_tween()
	_card_tween.tween_interval(CARD_HOLD)
	_card_tween.tween_callback(_drop_card)


func _on_used(id: StringName) -> void:
	if id == _card_of:
		_drop_card()


func _drop_card() -> void:
	_card_of = &""
	set_physics_process(false)
	_card_tween.kill()
	_card_tween = create_tween()
	_card_tween.tween_property(_card, "modulate:a", 0.0, CARD_FADE)
