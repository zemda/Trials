class_name StagePole
extends StaticBody2D
## a stagehand bars the way to the right until whoever he waits for has stood there a moment
## that is the puppet, and he himself as long as there is none. going left is always free

signal lifted

const TILE := 16.0
## px before the pole that count as there
const NEAR := 24.0
const RISES := 0.15
const WOOD := Color(0.75, 0.75, 0.78)

@export var stage: TakeStage
## seconds
@export var waits := 0.45
## tiles, more than he can get over from a head and a wall
@export_range(1, 24) var height := 14

var _counted := 0
var _risen := 0.0

@onready var _shape: CollisionShape2D = $Shape


func _ready() -> void:
	process_physics_priority = 5
	var box := RectangleShape2D.new()
	box.size = Vector2(height * TILE, 4.0)
	_shape.shape = box
	_shape.position = Vector2(0.0, -height * TILE / 2.0)
	if not stage.is_node_ready():
		await stage.ready
	stage.began.connect(close)
	stage.cast.round_began.connect(close)


func is_up() -> bool:
	return _counted >= _due()


func close() -> void:
	_counted = 0
	_risen = 0.0
	_shape.set_deferred(&"disabled", false)
	queue_redraw()


func _physics_process(delta: float) -> void:
	if is_up():
		if _risen < 1.0:
			_risen = minf(_risen + delta / RISES, 1.0)
			queue_redraw()
		return
	if _counted == 0 and not _is_waited_for():
		return
	_counted += 1
	queue_redraw()
	if is_up():
		_shape.set_deferred(&"disabled", true)
		lifted.emit()


func _due() -> int:
	return roundi(waits * Engine.physics_ticks_per_second)


func _is_waited_for() -> bool:
	if not stage.cast.knows_anyone():
		return not stage.player.is_dead and _is_before(stage.player.global_position)
	return stage.cast.puppets.any(func(puppet: TakePuppet) -> bool:
		return puppet.knows_a_take() and not puppet.is_held and _is_before(puppet.global_position))


func _is_before(feet: Vector2) -> bool:
	var at := to_local(feet)
	return at.x > -NEAR and at.x <= 0.0 and at.y > -48.0 and at.y < 8.0


func _draw() -> void:
	var lift := Vector2(0.0, -_risen * (height * TILE - 40.0))
	draw_line(lift, lift + Vector2(0.0, -height * TILE), WOOD, 4.0)
	# the stagehand, and how far he has got with his count
	draw_rect(Rect2(6.0, -26.0, 10.0, 26.0), Color(0.3, 0.3, 0.34))
	draw_circle(Vector2(11.0, -31.0), 5.0, Color(0.3, 0.3, 0.34))
	draw_line(Vector2(6.0, -20.0), lift * 0.15 + Vector2(0.0, -20.0), WOOD, 2.0)
	if _counted > 0 and not is_up():
		draw_arc(Vector2(11.0, -46.0), 6.0, -PI / 2.0, -PI / 2.0 + TAU * _counted / _due(), 24, Color.WHITE, 2.0)
