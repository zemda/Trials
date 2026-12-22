class_name HouseInside
extends Node2D
## a floor under the ridge with a door in both end walls, porches beside them and a hatch a dash breaks

## he came in under the roof
signal entered

const DOOR := 48.0
const WALL := 8.0
# px under the ridge
const CEILING_TOP := 6.0
const CEILING_DEEP := 6.0
const LID := 12.0
# px the ceiling stops short of the lid on each side, so a near miss still gets out
const LEEWAY := 4.0
const SLAB := 8.0
# a dash breaks the lid this far before it gets there
const REACH := Vector2(4.0, 16.0)
const FADES := 0.25
const BACK := Color(0.1, 0.11, 0.12)
const STONE := Color(0.24, 0.27, 0.28)
const LINE := Color(0.72, 0.8, 0.8)
const CARRIES := Color.WHITE
const WARM := Color(1.0, 0.62, 0.26, 0.5)

@export var house: WalkingHouse
## px of porch beside the left and the right wall, 0 for none
@export var porches := Vector2.ZERO
## left end from the middle and width in px, none at 0
@export var hatch := Vector2.ZERO
## what stands in there, x 0 is the middle of the house and y 0 its ridge
@export var room: CanvasItem

static var _shelter: HouseInside = null

var is_broken := false
var is_shut := false

var _walls: Array[CollisionShape2D] = []
var _doors: Array[CollisionShape2D] = []
var _lid: CollisionShape2D
var _open := 0.0:
	set(value):
		_open = value
		if room != null:
			room.modulate.a = value
var _carries := false
var _inside := false


func _init() -> void:
	# after the house has moved
	process_physics_priority = -9
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	z_index = -1
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _enter_tree() -> void:
	RenderingServer.frame_pre_draw.connect(_show)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_show)
	_leave()


func _ready() -> void:
	_open = 0.0
	if house.is_node_ready():
		_build()
	else:
		house.ready.connect(_build)


## nothing that sweeps past the house reaches him now
static func shelters_him() -> bool:
	return _shelter != null


func reset() -> void:
	is_broken = false
	_open = 0.0
	_inside = false
	_leave()
	if _lid != null:
		_lid.set_deferred(&"disabled", false)
	_set_shut(false)
	queue_redraw()


## the doors fall to, only the hatch is left
func shut() -> void:
	_set_shut(true)
	queue_redraw()


func _build() -> void:
	var build := house.build
	var half := build.wall
	house.add_floor(Rect2(-half - porches.x, build.ridge, half * 2.0 + porches.x + porches.y, SLAB))
	var ceilings: Array[Vector2] = [Vector2(-half, half)]
	if hatch.y > 0.0:
		ceilings = [Vector2(-half, hatch.x - LEEWAY), Vector2(hatch.x + hatch.y + LEEWAY, half)]
		house.open_roof(hatch.x, hatch.x + hatch.y)
		_lid = house.add_floor(Rect2(hatch.x, 0.0, hatch.y, LID), false)
	for span in ceilings:
		house.add_shape(Rect2(span.x, CEILING_TOP, span.y - span.x, CEILING_DEEP))
	var high := build.ridge - DOOR
	for side: float in [-1.0, 1.0]:
		var x := side * (half - WALL * 0.5)
		# turned on its side and one way, so it only stops who comes from outside
		var wall := house.add_shape(Rect2(x - high * 0.5, (high - WALL) * 0.5, high, WALL))
		wall.rotation = side * PI * 0.5
		wall.one_way_collision = true
		_walls.append(wall)
		_doors.append(house.add_shape(Rect2(x - WALL * 0.5, high, WALL, DOOR)))
	_set_shut(false)


func _set_shut(shut_now: bool) -> void:
	is_shut = shut_now
	for wall in _walls:
		wall.set_deferred(&"one_way_collision", not shut_now)
	for door in _doors:
		door.set_deferred(&"disabled", not shut_now)


func _physics_process(delta: float) -> void:
	var player := GameManager.get_player()
	var here := house.is_here()
	var inside := false
	if here and player != null:
		var body := player.body_rect()
		var ridge := Vector2(house.global_position.x, house.deck_height())
		var feet := body.end.y - ridge.y
		inside = feet > LID and feet < house.build.ridge + SLAB and absf(body.get_center().x - ridge.x) < house.build.wall
		if _lid != null and not is_broken and player.fsm.current_state.state_name == &"DASH":
			var lid := Rect2(ridge + Vector2(hatch.x, 0.0), Vector2(hatch.y, LID))
			if body.grow_individual(REACH.x, REACH.y, REACH.x, REACH.y).intersects(lid):
				_break()
	if inside != _inside:
		_inside = inside
		if inside:
			_shelter = self
			entered.emit()
		else:
			_leave()
	var open := move_toward(_open, float(inside), delta / FADES)
	if open != _open or here != _carries:
		_open = open
		_carries = here
		queue_redraw()


func _leave() -> void:
	if _shelter == self:
		_shelter = null


func _break() -> void:
	is_broken = true
	_lid.set_deferred(&"disabled", true)
	GameManager.get_player().camera.shake(4.0, 0.2)
	queue_redraw()


func _show() -> void:
	visible = house.is_seen()
	if visible:
		HouseRows.show_at(self, house.on_picture(Vector2.ZERO))


func _draw() -> void:
	var half := house.build.wall
	var floor_y := house.build.ridge
	var top := CEILING_TOP + CEILING_DEEP
	if _open > 0.0:
		draw_rect(Rect2(-half, top, half * 2.0, floor_y - top), Color(BACK, _open))
		draw_line(Vector2(-half, floor_y), Vector2(half, floor_y), Color(LINE, _open), 2.0)
		draw_line(Vector2(-half, top), Vector2(half, top), Color(LINE, _open), 1.0)
		for side: float in [-1.0, 1.0]:
			draw_line(Vector2(side * half, top), Vector2(side * half, floor_y - DOOR), Color(LINE, _open), WALL * 0.5)
	for side: float in [-1.0, 1.0]:
		var door := Rect2(side * half - (WALL if side > 0.0 else 0.0), floor_y - DOOR, WALL, DOOR)
		draw_rect(door, STONE if is_shut else BACK)
		draw_rect(door, LINE, false, 1.0)
		var porch_wide := porches.x if side < 0.0 else porches.y
		if porch_wide > 0.0 and not is_shut:
			_draw_light(side * half, side * porch_wide, floor_y)
	for porch in [Rect2(-half - porches.x, floor_y, porches.x, SLAB), Rect2(half, floor_y, porches.y, SLAB)]:
		if porch.size.x > 0.0:
			draw_rect(porch, STONE)
			draw_rect(Rect2(porch.position, Vector2(porch.size.x, 2.0)), CARRIES if _carries else LINE)
	if _lid != null and not is_broken:
		var lid := Rect2(hatch.x, 0.0, hatch.y, LID)
		draw_rect(lid, STONE)
		draw_rect(lid, CARRIES if _carries else LINE, false, 1.0)
		for i in range(1, 4):
			draw_line(Vector2(hatch.x + hatch.y * i / 4.0 - 4.0, 0.0), Vector2(hatch.x + hatch.y * i / 4.0 + 4.0, LID), LINE, 1.0)


# falls out of the open door onto the porch
func _draw_light(x: float, reach: float, y: float) -> void:
	var gone := Color(WARM, 0.0)
	draw_polygon([Vector2(x, y - DOOR), Vector2(x + reach, y), Vector2(x, y)], [WARM, gone, WARM])
	draw_rect(Rect2(minf(x, x - signf(reach) * WALL), y - DOOR, WALL, DOOR), WARM)
