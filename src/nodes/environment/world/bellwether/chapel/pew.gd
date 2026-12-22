class_name ChapelPew
extends StaticBody2D

const RIDER_REACH := 3.0
const ART := preload("res://assets/sprites/world/chapel/pew.svg")
const DEAD: Array[Texture2D] = [preload("res://assets/sprites/world/chapel/dead_a.svg"), preload("res://assets/sprites/world/chapel/dead_b.svg")]
# one is empty
const SEATS: Array[float] = [-31.0, -12.0, 31.0]

@export var width := 80.0
@export var goes := 256.0

var _start := 0.0
var _is_over := false
var _sways := 0.0
var _swim := RigSpring.new(0.5, 0.95)


func _init() -> void:
	# he is carried before he moves
	process_physics_priority = -10
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	add_to_group(Chapel.LOOSE)


func _ready() -> void:
	_start = position.x


func footfall() -> void:
	_is_over = not _is_over


func reset() -> void:
	_is_over = false
	_swim.snap(0.0)
	position.x = _start


func _physics_process(delta: float) -> void:
	var rider := _rider()
	var was := position.x
	position.x = _start + _swim.step(goes if _is_over else 0.0, delta)
	force_update_transform()
	if rider != null:
		rider.global_position.x += position.x - was


func _rider() -> Player:
	var player := GameManager.get_player()
	if player == null or player.is_dead or not player.is_on_floor():
		return null
	var body := player.body_rect()
	var on_it := absf(body.end.y - global_position.y) < RIDER_REACH and absf(body.get_center().x - global_position.x) < (width + body.size.x) * 0.5
	return player if on_it else null


func _process(_delta: float) -> void:
	_sways += _delta
	queue_redraw()


func _draw() -> void:
	for x in SEATS:
		draw_set_transform(Vector2(x, 9.0), sin(_sways * 1.7 + x) * 0.06)
		draw_texture(DEAD[int(x > 0.0)], Vector2(-11.0, -38.0))
	draw_set_transform(Vector2.ZERO)
	draw_texture(ART, Vector2(-46.0, -17.0))
