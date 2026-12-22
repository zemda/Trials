class_name AbilityShrine
extends Area2D

signal taken

const BOB_SPEED := 2.5

@export var ability: int = 1
@export var taken_tint := Color(0.45, 0.45, 0.5, 0.6)
@export var bob_height := 2.0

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
	_icon.position = _icon_rest + Vector2(0.0, sin(_clock * BOB_SPEED) * bob_height)


func is_taken() -> bool:
	return _player.abilities.has(AbilityCatalog.def_of_flag(ability).id)


func _refresh() -> void:
	_icon.modulate = taken_tint if is_taken() else Color.WHITE


func _on_body_entered(body: Node2D) -> void:
	if body is Player and not body.is_dead and body.abilities.grant(ability):
		taken.emit()
