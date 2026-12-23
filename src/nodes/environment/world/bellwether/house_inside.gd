class_name HouseInside
extends Node2D
## a floor under the ridge with a door in both end walls, porches beside them and a hatch a dash breaks

## he came in under the roof
signal entered
signal broke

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
var _dark := false
var _inside := false
var _painter := InsidePainter.new()

@onready var _chips: CPUParticles2D = $Chips
@onready var _weed_left: Sprite2D = $WeedLeft
@onready var _weed_right: Sprite2D = $WeedRight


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
	_hang(_weed_left, -half, porches.x)
	_hang(_weed_right, half, porches.y)


func _hang(weed: Sprite2D, x: float, porch: float) -> void:
	weed.visible = porch > 0.0
	weed.position = Vector2(minf(x, x + signf(x) * porch), house.build.ridge + SLAB)
	weed.region_rect.size.x = porch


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
	if open != _open or here != _carries or house.blackout != _dark:
		_open = open
		_carries = here
		_dark = house.blackout
		queue_redraw()


func _leave() -> void:
	if _shelter == self:
		_shelter = null


func _break() -> void:
	is_broken = true
	_lid.set_deferred(&"disabled", true)
	_chips.position = Vector2(hatch.x + hatch.y * 0.5, LID * 0.5)
	_chips.emission_rect_extents = Vector2(hatch.y, LID) * 0.5
	_chips.restart()
	GameManager.get_player().camera.shake(4.0, 0.2)
	broke.emit()
	queue_redraw()


func _show() -> void:
	visible = house.is_seen()
	if visible:
		HouseRows.show_at(self, house.on_picture(Vector2.ZERO))


func _draw() -> void:
	var half := house.build.wall
	var floor_y := house.build.ridge
	if _open > 0.0:
		_painter.room(self, half, CEILING_TOP + CEILING_DEEP, floor_y, _open)
	_painter.end_wall(self, -1.0, half, floor_y, porches.x, is_shut, not _dark, _carries)
	_painter.end_wall(self, 1.0, half, floor_y, porches.y, is_shut, not _dark, _carries)
	if _lid != null:
		_painter.hatch(self, hatch.x, hatch.y, LID, is_broken, _carries)
