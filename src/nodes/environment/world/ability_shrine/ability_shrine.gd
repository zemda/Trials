class_name AbilityShrine
extends Area2D

const TAKEN_TINT := Color(0.45, 0.45, 0.5, 0.6)
const BOB_HEIGHT := 2.0
const BOB_SPEED := 2.5

@export var ability: int = 1

var _player: Player
var _clock := 0.0

@onready var _icon: Sprite2D = $Icon
@onready var _icon_rest: Vector2 = _icon.position


func _validate_property(property: Dictionary) -> void:
	if property.name == "ability":
		property.hint = PROPERTY_HINT_ENUM
		property.hint_string = AbilityCatalog.enum_hint()


func _init() -> void:
	collision_layer = 0
	collision_mask = 2
	monitorable = false


func _ready() -> void:
	_icon.texture = AbilityCatalog.def_of_flag(ability).icon
	_player = GameManager.get_player()
	_player.abilities.changed.connect(_refresh)
	body_entered.connect(_on_body_entered)
	_refresh()


func _process(delta: float) -> void:
	_clock += delta
	_icon.position = _icon_rest + Vector2(0.0, sin(_clock * BOB_SPEED) * BOB_HEIGHT)


func is_taken() -> bool:
	return _player.abilities.has(AbilityCatalog.def_of_flag(ability).id)


func _refresh() -> void:
	_icon.modulate = TAKEN_TINT if is_taken() else Color.WHITE


func _on_body_entered(body: Node2D) -> void:
	if body is Player and not body.is_dead:
		body.abilities.grant(ability)
