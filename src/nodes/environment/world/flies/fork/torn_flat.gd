class_name TornFlat
extends Node2D
## A flat before another way. As he comes near a hand strikes it, it tears off its battens and falls.

signal torn

const TILE := 16.0
const CANVAS := Color(0.31, 0.27, 0.25)
const EDGE := Color(0.72, 0.68, 0.6)

@export var hand: BoneHand
## tiles, from its lower left corner
@export var size := Vector2(12.0, 26.0)
## he only has to be in there, px round its place
@export var sees := Rect2(-420.0, -200.0, 420.0, 220.0)
@export var waits := 0.6

var _time := 0.0
var _falls := -1.0


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	hand.struck.connect(_on_struck)


func reset() -> void:
	_time = 0.0
	_falls = -1.0
	visible = true
	set_physics_process(true)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _falls >= 0.0:
		_falls += delta
		queue_redraw()
		if _falls > 1.5:
			visible = false
			set_physics_process(false)
		return
	var player := GameManager.get_player()
	if player.is_dead or not sees.has_point(to_local(player.global_position)):
		return
	_time += delta
	if _time > waits and hand.is_resting():
		_time = -INF
		hand.strike(to_global(Vector2(size.x * TILE * 0.5, 0.0)))


func _on_struck(at: Vector2) -> void:
	var here := to_local(at)
	if _falls < 0.0 and here.x > 0.0 and here.x < size.x * TILE:
		_falls = 0.0
		torn.emit()


func _draw() -> void:
	var box := Rect2(Vector2(0.0, -size.y) * TILE, size * TILE)
	var gone := maxf(_falls, 0.0)
	draw_set_transform(Vector2(0.0, 420.0 * gone * gone), 0.5 * gone * gone, Vector2(1.0, maxf(1.0 - gone * 0.5, 0.1)))
	draw_rect(box, Color(CANVAS, clampf(1.5 - gone, 0.0, 1.0)))
	draw_rect(box, Color(EDGE, clampf(1.5 - gone, 0.0, 1.0)), false, 2.0)
	for i in 3:
		var y := box.position.y + box.size.y * (i + 1) / 4.0
		draw_line(Vector2(0.0, y), Vector2(box.end.x, y), Color(EDGE, 0.3 * clampf(1.5 - gone, 0.0, 1.0)), 2.0)
