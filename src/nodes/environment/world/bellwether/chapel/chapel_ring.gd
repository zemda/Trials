class_name ChapelRing
extends Area2D

signal jerked

const LAYER := 16
const ART := preload("res://assets/sprites/world/chapel/ring.svg")
# up to the roof of the nave
const HIGH := 390.0
const KICK := 150.0

var is_free := false:
	set(value):
		is_free = value
		visible = value
		collision_layer = LAYER if value else 0

var _hangs := Vector2.ZERO
var _swing := RigSpring.new(0.5, 0.36)


func _init() -> void:
	add_to_group(&"Hookable")
	# he hangs under it instead of circling
	add_to_group(&"ride_hook")
	add_to_group(Chapel.LOOSE)


func _ready() -> void:
	_hangs = position


func reset() -> void:
	_swing.snap(0.0)


func footfall() -> void:
	_swing.velocity += KICK
	if is_free:
		jerked.emit()


func hang(drop: float, delta: float) -> void:
	_swing.step(0.0, delta)
	if is_free:
		position = _hangs + Vector2(_swing.value, drop)
		var player := GameManager.get_player()
		if player != null and player.is_hooked():
			HouseRows.row = 0.0


func let_go() -> void:
	is_free = false
	var player := GameManager.get_player()
	if player.is_hooked():
		player.hook.let_go()


func _draw() -> void:
	ChapelGallery.draw_chain(self, Vector2(0.0, -18.0), HIGH)
	draw_texture(ART, Vector2(-15.0, -23.0))
