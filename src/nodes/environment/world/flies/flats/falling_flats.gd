class_name FallingFlats
extends Node2D
## They throw the scenery down the shaft. Each flat is as wide as it and has one opening, light falls through that before the flat comes.

## its light goes on, it will fall there
signal announced(at: Vector2)
signal thrown(at: Vector2)
## on the ledges over the floor
signal broke(at: Vector2)

const TILE := 16.0
const LIGHT := Color(1.0, 0.93, 0.76)
const TONES: Array[Color] = [Color(0.2, 0.27, 0.33), Color(0.33, 0.21, 0.2), Color(0.3, 0.29, 0.22), Color(0.24, 0.25, 0.29)]
const EDGE := Color(0.72, 0.68, 0.6)
## one is just gone and the next lit at most
const AT_ONCE := 5
const MANY := 1 << 30

## of the shaft in tiles, its place is the left end of its floor
@export var width := 36.0
@export var height := 46.0
## middles of the openings one after the other, then from the first again, tiles from the left
@export var openings := PackedFloat32Array([18.0])
@export var opening := 5.0
## tiles, from its lower edge up
@export var thick := 3.0
@export var speed := 12.0
@export var every := 2.4
## s the light falls to him before the flat is there
@export var light := 1.4
## tiles over the floor they break at, below it he is safe. The first is thrown when he gets higher
@export var from_height := 6.0

## s since the first was thrown, below 0 none is
var time := -1.0

var _last := MANY

var _sees_him := false
var _last_announced := -1
var _last_heard := -1
var _last_broken := -1

@onready var _player: Player = GameManager.get_player()


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	# after he has moved
	process_physics_priority = 10


func reset() -> void:
	time = -1.0
	_last = MANY
	_last_announced = -1
	_last_heard = -1
	_last_broken = -1
	queue_redraw()


## none is thrown any more, those on their way still come down
func stop() -> void:
	_last = _newest() if time >= light else -1


## px of the lower edge of one over the floor
func edge_of(nth: int) -> float:
	return (height + thick - (time - nth * every - light) * speed) * TILE


func middle_of(nth: int) -> float:
	return openings[nth % openings.size()] * TILE


## s until its lower edge is at this height
func comes_in(nth: int, up: float) -> float:
	return nth * every + light + (height + thick - up / TILE) / speed - time


## px he is over the floor
func height_of(body: Rect2) -> float:
	return global_position.y - body.position.y


func _physics_process(delta: float) -> void:
	var body := _player.body_rect()
	var place := body.get_center() - global_position
	_sees_him = place.x > 0.0 and place.x < width * TILE and -place.y < (height + 4.0) * TILE and place.y < TILE
	if time < 0.0 and (not _sees_him or -place.y < from_height * TILE or _player.is_dead):
		return
	# the first one is on its way to him at once
	time = maxf(time, 0.0) + delta
	if _last_announced < _last and int(time / every) > _last_announced:
		_last_announced = int(time / every)
		announced.emit(global_position + Vector2(middle_of(_last_announced), -height * TILE))
	var newest := _newest()
	if newest > _last_heard and newest <= _last and time >= light:
		_last_heard = newest
		thrown.emit(global_position + Vector2(middle_of(newest), -height * TILE))
	if _last_broken < _last and comes_in(_last_broken + 1, from_height * TILE) <= 0.0:
		_last_broken += 1
		broke.emit(global_position + Vector2(width * 0.5, -from_height) * TILE)
	if _sees_him and not _player.is_dead:
		_strike(body, newest)


func _newest() -> int:
	return int(maxf(time - light, 0.0) / every)


func _strike(body: Rect2, newest: int) -> void:
	for nth in range(maxi(newest - AT_ONCE, 0), mini(newest, _last) + 1):
		var edge := edge_of(nth)
		if edge < from_height * TILE:
			continue
		var flat := Rect2(global_position + Vector2(0.0, -edge - thick * TILE), Vector2(width, thick) * TILE)
		var hole := absf(body.get_center().x - global_position.x - middle_of(nth)) + body.size.x * 0.5
		if flat.intersects(body) and hole > opening * TILE * 0.5:
			_player.die()
			return


func _process(_delta: float) -> void:
	if time >= 0.0:
		queue_redraw()


func _draw() -> void:
	if time < 0.0:
		return
	var ahead := Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second * speed * TILE
	var view := DepthPlane.view_rect(get_viewport())
	view.position -= global_position
	var his := maxf(height_of(_player.body_rect()), from_height * TILE)
	var newest := mini(int(time / every), _last)
	for nth in range(maxi(newest - AT_ONCE, 0), newest + 1):
		_draw_light(nth, his, view)
	for nth in range(maxi(newest - AT_ONCE, 0), newest + 1):
		var edge := edge_of(nth) - ahead
		if edge > from_height * TILE and time > nth * every + light:
			_draw_flat(nth, edge, view)


# it falls down to him, so he sees one light at a time
func _draw_light(nth: int, his: float, view: Rect2) -> void:
	var left := comes_in(nth, his)
	if left > light or left < -thick / speed:
		return
	var strong := smoothstep(0.0, 0.18, light - left)
	var from := minf(edge_of(nth), (height + thick) * TILE)
	var column := Rect2(middle_of(nth) - opening * TILE * 0.5, -from, opening * TILE, from).intersection(view.grow(8.0))
	if column.has_area():
		draw_rect(column, Color(LIGHT, 0.2 * strong))
		draw_rect(column.grow_individual(-8.0, 0.0, -8.0, 0.0), Color(LIGHT, 0.14 * strong))


func _draw_flat(nth: int, edge: float, view: Rect2) -> void:
	var tone := TONES[nth % TONES.size()]
	var from := middle_of(nth) - opening * TILE * 0.5
	var to := from + opening * TILE
	for part: Vector2 in [Vector2(0.0, from), Vector2(to, width * TILE)]:
		var board := Rect2(part.x, -edge - thick * TILE, part.y - part.x, thick * TILE)
		if board.intersects(view) and board.has_area():
			draw_rect(board, tone)
			draw_rect(Rect2(board.position.x, board.end.y - 4.0, board.size.x, 4.0), EDGE)
			draw_rect(board, EDGE, false, 1.0)
