class_name SkullPlank
extends StageFloor
## carries as many as it has skulls, with one more on it it breaks. whole again each round

signal creaked
signal broke

const WOOD := Color(0.55, 0.55, 0.6)
const BONE := Color(0.92, 0.92, 0.88)
const STRAIN := Color(1.0, 0.45, 0.35)

@export_range(1, 4) var skulls := 1
## seconds one too many may stand on it
@export var gives_after := 0.25

var _strained := 0


func _ready() -> void:
	super()
	if not stage.is_node_ready():
		await stage.ready
	stage.began.connect(mend)
	stage.cast.round_began.connect(mend)


func is_broken() -> bool:
	return not visible


func mend() -> void:
	visible = true
	_shape.set_deferred(&"disabled", false)
	_strain(0)


func _physics_process(_delta: float) -> void:
	if is_broken():
		return
	if standing().size() <= skulls:
		_strain(0)
		return
	if _strained == 0:
		creaked.emit()
	_strain(_strained + 1)
	if _strained > roundi(gives_after * Engine.physics_ticks_per_second):
		visible = false
		_shape.set_deferred(&"disabled", true)
		broke.emit()


func _strain(ticks: int) -> void:
	if ticks == _strained:
		return
	_strained = ticks
	queue_redraw()


func _draw() -> void:
	var wide := length * TILE
	var share := _strained / (gives_after * Engine.physics_ticks_per_second)
	var sags := minf(share, 1.0) * 5.0
	var middle := Vector2(wide / 2.0, sags)
	var tint := STRAIN if _strained > 0 else WOOD
	draw_colored_polygon([Vector2.ZERO, middle, Vector2(wide, 0.0), Vector2(wide, THICK), middle + Vector2(0.0, THICK), Vector2(0.0, THICK)], tint)
	if _strained > 0:
		draw_polyline([middle + Vector2(-5.0, -1.0), middle + Vector2(2.0, 2.0), middle + Vector2(-2.0, 4.0), middle + Vector2(3.0, THICK + 1.0)], Color.BLACK, 1.0)
	for i in skulls:
		var at := Vector2(16.0 + i * 14.0, THICK + 6.0)
		draw_circle(at, 5.0, BONE)
		draw_rect(Rect2(at + Vector2(-2.5, 3.0), Vector2(5.0, 4.0)), BONE)
		draw_rect(Rect2(at + Vector2(-3.0, -1.0), Vector2(2.0, 2.0)), Color.BLACK)
		draw_rect(Rect2(at + Vector2(1.0, -1.0), Vector2(2.0, 2.0)), Color.BLACK)
