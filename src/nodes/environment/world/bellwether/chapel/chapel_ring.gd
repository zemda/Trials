class_name ChapelRing
extends Area2D

signal jerked
## he has hung here for so long that they call him
signal waited

const LAYER := 16
const ART := preload("res://assets/sprites/world/chapel/ring.svg")
# up to the roof of the nave
const HIGH := 390.0
const KICK := 150.0
const CALLS_AFTER := 4.0
# px from it, he has arrived
const THERE := 48.0

var is_free := false:
	set(value):
		is_free = value
		visible = value
		collision_layer = LAYER if value else 0

# s since he arrived at it, below 0 he has not
var hung := -1.0

var _hangs := Vector2.ZERO
var _swing := RigSpring.new(0.5, 0.36)


func _init() -> void:
	add_to_group(GrapplingHook.HOOKABLE)
	# he hangs under it instead of circling
	add_to_group(GrapplingHook.RIDE)
	add_to_group(Chapel.LOOSE)


func _ready() -> void:
	_hangs = position


func reset() -> void:
	_swing.snap(0.0)
	hung = -1.0


func footfall() -> void:
	_swing.velocity += KICK
	if is_free:
		jerked.emit()


func hang(drop: float, delta: float) -> void:
	_swing.step(0.0, delta)
	var player := GameManager.get_player()
	var has_him := is_free and player != null and player.is_hooked()
	if is_free:
		position = _hangs + Vector2(_swing.value, drop)
	var is_there := has_him and (hung >= 0.0 or player.global_position.distance_to(global_position) < THERE)
	hung = maxf(hung, 0.0) + delta if is_there else -1.0
	if has_him:
		HouseRows.row = 0.0
		if fmod(hung, CALLS_AFTER) < delta and hung > 1.0:
			waited.emit()


func let_go() -> void:
	is_free = false
	var player := GameManager.get_player()
	if player.is_hooked():
		player.hook.let_go()


func _draw() -> void:
	ChapelGallery.draw_chain(self, Vector2(0.0, -18.0), HIGH)
	draw_texture(ART, Vector2(-15.0, -23.0))
