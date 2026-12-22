class_name ChapelLight
extends DepthPlane
# hangs in her nave and swings at every step she takes

# seconds there and back
const SWINGS := 4.0
const RESTS := 0.32
const PUSH := 0.16
const CALM := 1.7
const GOES_OUT := 1.4

## hangs here, x and y from her, z behind the play plane
@export var hook := Vector3(288.0, -512.0, 104.0)
## px from the hook to its flames
@export var rope := 128.0
## both with the hook in the middle of the upper edge
@export var art: Texture2D
@export var lights: Texture2D
## what it throws on the wall
@export var glow: Node2D

var chapel: Chapel
# when a bell rings
var flare := 0.0
# 0 once she lies on the ground
var stays := 1.0

var _figure: ChapelFigure
var _angle := 0.0
var _turns := 0.0
var _last := 0.0


static func find(from: Node) -> Chapel:
	for node in from.get_tree().get_nodes_in_group(LevelManager.STANDS_STILL):
		if node is Chapel:
			return node
	return null


func _init() -> void:
	add_to_group(Chapel.LOOSE)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	chapel = find(self)
	if chapel == null:
		set_physics_process(false)
		return
	_figure = chapel.get_node(^"Figure")
	chapel.bell.struck.connect(func() -> void: flare = 1.0)
	super()


func footfall() -> void:
	_turns += PUSH * (1.0 if _turns >= 0.0 else -1.0)


func _physics_process(delta: float) -> void:
	_last = _angle
	var pull := TAU / SWINGS
	_turns -= (_angle * pull * pull + _turns * RESTS) * delta
	_angle += _turns * delta
	flare *= exp(-CALM * delta)
	stays = move_toward(stays, 0.0 if chapel.drop > 24.0 else 1.0, delta / GOES_OUT)


func swing() -> float:
	return lerpf(_last, _angle, Engine.get_physics_interpolation_fraction())


func lamp() -> Vector3:
	var way := Vector2(0.0, rope).rotated(swing())
	return hook + Vector3(way.x, way.y, 0.0)


# a place in her as it is seen on the play plane
func seen(spot: Vector3, center: Vector2) -> Vector2:
	var pose: ChapelPose = _figure.shown_pose()
	var at := ChapelBrush.PIVOT + (Vector2(spot.x, spot.y) - ChapelBrush.PIVOT).rotated(pose.lean)
	at += chapel.global_position + Vector2(0.0, pose.drop + pose.sink)
	return center + (at - center) * HousePainter.size_at(spot.z)


func _process(_delta: float) -> void:
	visible = chapel != null and _figure.shown_pose().inside > 0.0
	if visible:
		queue_redraw()


func _follow_view() -> void:
	set_instance_shader_parameter(HouseFigure.DEPTH, ChapelFigure.ROOM)
	set_instance_shader_parameter(HouseFigure.WATERLINE, 1.0e5)
	if glow != null and chapel != null:
		glow.position = seen(lamp(), view_center(get_viewport()))
		glow.modulate.a = stays * (1.0 + flare)


func _draw() -> void:
	if art == null or chapel == null:
		return
	var top := seen(hook, view_center(get_viewport()))
	var corner := Vector2(art.get_width() * -0.5, 0.0)
	draw_set_transform(top, swing(), Vector2.ONE * HousePainter.size_at(hook.z))
	draw_texture(art, corner, HousePainter.BODY)
	draw_texture(lights, corner, HousePainter.LIGHTS * Color(1.0 + flare, 1.0, 1.0))
