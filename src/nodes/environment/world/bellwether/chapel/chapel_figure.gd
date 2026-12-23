class_name ChapelFigure
extends TickView

const HERE := -2
const BEFORE := 3
# of the haze in her nave
const ROOM := 40.0

@export var build: HouseBuild

var _body := ChapelBody.new()
var _nave := ChapelRoom.new()
var _front := ChapelFront.new()
var _legs := ChapelLegs.new()
var _falling := ChapelFalls.new()
# who paints together on one canvas
var _near_ones: Array[ChapelBrush] = [_legs, _body]
var _behind_her: Array[ChapelBrush] = [_nave, _body]
var _front_only: Array[ChapelBrush] = [_front]
var _rear: Array[ChapelBrush] = [_front, _legs]
var _falling_only: Array[ChapelBrush] = [_falling]

@onready var _far: Node2D = $Far
@onready var _room: Node2D = $Room
@onready var _facade: Node2D = $Facade
@onready var _falls: Node2D = $Falls


func _init() -> void:
	setup(ChapelPose, _paint)


func _ready() -> void:
	for brush: ChapelBrush in [_body, _nave, _front, _legs, _falling]:
		brush.build = build
		brush.water = global_position.y + ChapelBrush.BED_Y
	_far.draw.connect(_paint_far)
	_room.draw.connect(_paint_room)
	_facade.draw.connect(_paint_facade)
	_falls.draw.connect(_paint_falls)
	super()


# of the feet when she stands square, rear and front, near and far
func places() -> PackedVector2Array:
	var half := Vector2(ChapelBrush.PIVOT.x - build.hips, ChapelBrush.PIVOT.x + build.hips)
	return [Vector2(half.x, 0.0), Vector2(half.y, 0.0), Vector2(half.x, build.depth), Vector2(half.y, build.depth)]


func _process(delta: float) -> void:
	super(delta)
	_far.queue_redraw()
	_room.queue_redraw()
	_facade.queue_redraw()
	_falls.queue_redraw()


func _begin(canvas: Node2D, z: float, with: Array[ChapelBrush]) -> void:
	var center := DepthPlane.view_center(get_viewport())
	var pose: ChapelPose = shown_pose()
	canvas.set_instance_shader_parameter(HouseFigure.DEPTH, z - HouseRows.eye())
	canvas.set_instance_shader_parameter(HouseFigure.WATERLINE, center.y + (with[0].water - center.y) * HousePainter.size_at(z))
	for brush in with:
		brush.begin(canvas, pose, center)


func _paint(_canvas: CanvasItem, _pose: ChapelPose) -> void:
	z_index = BEFORE if HouseRows.eye() > HouseRows.HALF else HERE
	_begin(self, 0.0, _near_ones)
	_legs.legs(0)
	_body.walls()
	_body.end()


func _paint_far() -> void:
	_begin(_far, build.depth, _rear)
	if HouseRows.eye() > 1.0:
		_front.rear()
	_legs.legs(2)
	_legs.end()


func _paint_room() -> void:
	_begin(_room, ROOM, _behind_her)
	if shown_pose().inside > 0.0:
		_nave.room()
	_body.belly()
	_body.end()


func _paint_facade() -> void:
	var inside: float = shown_pose().inside
	_facade.modulate.a = 1.0 - inside
	if inside < 1.0:
		_begin(_facade, 0.0, _front_only)
		_front.facade()
		_front.end()


# in the row he is in, whichever that is
func _paint_falls() -> void:
	if shown_pose().torn:
		_begin(_falls, HouseRows.eye(), _falling_only)
		_falling.torn_off()
		_falling.end()
