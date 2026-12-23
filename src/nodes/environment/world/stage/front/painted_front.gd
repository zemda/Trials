class_name PaintedFront
extends StaticBody2D
## Canvas from the boards to the flies. A dash tears a hole into it, his own or that of his old self in horns, whose shadow grows on it before.

signal torn(at: Vector2)

const TILE := 16.0
const DARK := Color(0.03, 0.03, 0.05)

## tiles, over its place
@export var size := Vector2(0.5, 20.0)
## tiles of the wall that are seen behind the play plane, below 0 to the left
@export var shows := -4.0
## tiles over itself, its right end is the solid edge
@export var skin: Texture2D
@export var hole := 4.0
## tiles over its place, a lamp behind it shines through there, 0 is none
@export var lit := 0.0
@export var light: Texture2D
@export var stage: TakeStage
## s until a new one is let down, 0 waits for the next take
@export var new_after := 0.0
@export var comes_in := 0.8
## tiles from which the shadow of who comes grows
@export var sees := 14.0

## px over its place, x is higher up
var gap := Vector2.ZERO
## how far a new one has come down, 1 on the boards
var down := 1.0

var _near := 0.0
var _comes_from := 1.0

@onready var _upper: CollisionShape2D = $Upper
@onready var _lower: CollisionShape2D = $Lower
@onready var _shreds: CPUParticles2D = $Shreds
@onready var _fsm: FSM = $FSM


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	for shape: CollisionShape2D in [_upper, _lower]:
		shape.shape = RectangleShape2D.new()
	if stage != null:
		stage.began.connect(reset)
	_fsm.set_host(self)


func reset() -> void:
	_fsm.change_state_to_default()


func _physics_process(delta: float) -> void:
	_fsm.step(delta)


func is_whole() -> bool:
	return down >= 1.0 and gap == Vector2.ZERO


## by who dashes into it
func hit_by_dash(place: Vector2, way: float) -> bool:
	if not is_whole():
		return false
	var middle := global_position.y - place.y
	var low := maxf(middle - hole * TILE * 0.35, 0.0)
	if low < TILE:
		low = 0.0
	gap = Vector2(low + hole * TILE, low)
	_shreds.position = Vector2(0.0, -(gap.x + gap.y) * 0.5)
	_shreds.direction = Vector2(way, -0.3)
	_shreds.reset_physics_interpolation()
	_shreds.restart()
	torn.emit(Vector2(global_position.x, place.y))
	_fsm.change_state_to(_fsm.states["TORN"])
	return true


## solid is what is left of it
func close(is_solid := true) -> void:
	collision_layer = 1 if is_solid else 0
	_fill(_upper, size.y * TILE, gap.x)
	_fill(_lower, gap.y, 0.0)
	queue_redraw()


func _fill(shape: CollisionShape2D, top: float, bottom: float) -> void:
	shape.disabled = top <= bottom
	(shape.shape as RectangleShape2D).size = Vector2(size.x * TILE, maxf(top - bottom, 1.0))
	shape.position = Vector2(0.0, -(top + bottom) * 0.5)


## him or a puppet in horns
func is_free() -> bool:
	var body := GameManager.get_player().body_rect().grow(4.0)
	var strip := Rect2(global_position - Vector2(size.x * TILE * 0.5, size.y * TILE), size * TILE)
	return not strip.intersects(body)


## the one who comes in horns, true when he is through
func watch() -> bool:
	var near := 0.0
	if stage != null:
		for puppet in stage.cast.puppets:
			if puppet.part == null or puppet.is_held or puppet.costume() == null or not puppet.costume().strikes.has_area():
				continue
			var up := global_position.y - puppet.global_position.y
			if up < -TILE or up > size.y * TILE:
				continue
			var away := puppet.global_position.x - global_position.x
			if absf(away) < TILE * 1.4:
				return hit_by_dash(puppet.global_position, float(puppet.looks()))
			near = maxf(near, 1.0 - absf(away) / (sees * TILE))
			_comes_from = up
	if near != _near:
		_near = near
		queue_redraw()
	return false


func _draw() -> void:
	var top := -size.y * TILE
	var bottom := lerpf(top, 0.0, down)
	var left := minf(shows, 0.0) * TILE
	var whole := Rect2(left, top, size.x * TILE * 0.5 - left, bottom - top)
	if gap == Vector2.ZERO or gap.x <= -bottom or gap.y >= -top:
		_strip(whole, bottom)
	else:
		if -top > gap.x:
			_strip(Rect2(whole.position, Vector2(whole.size.x, -gap.x - top)), bottom)
		if -bottom < gap.y:
			_strip(Rect2(left, -gap.y, whole.size.x, gap.y + bottom), bottom)
	if _near > 0.0 and gap == Vector2.ZERO:
		_draw_shadow()


# the pattern hangs with it
func _strip(rect: Rect2, bottom: float) -> void:
	var from := Vector2(skin.get_width() - size.x * TILE * 0.5 + rect.position.x, rect.position.y - bottom)
	draw_texture_rect_region(skin, rect, Rect2(from, rect.size))
	if lit > 0.0:
		_shine_through(rect)


# the lamp stays where it is while the canvas comes down
func _shine_through(rect: Rect2) -> void:
	var pool := Rect2(Vector2(size.x * TILE * 0.5 - light.get_width(), -lit * TILE - light.get_height() * 0.5), light.get_size())
	var seen := pool.intersection(rect)
	if seen.has_area():
		draw_texture_rect_region(light, seen, Rect2(seen.position - pool.position, seen.size))


# a head with horns, as wide as the canvas when he is there
func _draw_shadow() -> void:
	var grown := lerpf(0.35, 1.0, _near * _near)
	var tone := Color(DARK, smoothstep(0.0, 0.4, _near) * 0.9)
	var middle := Vector2(shows * TILE * 0.5, -_comes_from - 34.0 * grown)
	draw_set_transform(middle, 0.0, Vector2.ONE * grown * 2.0)
	draw_circle(Vector2(0.0, 4.0), 11.0, tone)
	draw_colored_polygon(PackedVector2Array([Vector2(-14, 24), Vector2(-9, 10), Vector2(9, 10), Vector2(14, 24)]), tone)
	for side: float in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([Vector2(4 * side, -4), Vector2(10 * side, 2), Vector2(19 * side, -6), Vector2(18 * side, -17), Vector2(13 * side, -8)]), tone)
	draw_set_transform(Vector2.ZERO)
