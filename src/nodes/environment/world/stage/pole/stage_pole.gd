class_name StagePole
extends StaticBody2D
## a stagehand bars the way to the right until whoever he waits for has stood there a moment
## that is the puppet, and he himself as long as there is none. going left is always free

signal lifted

const TILE := 16.0
## px before the pole that count as there
const NEAR := 24.0
const RISES := 0.15
## px it comes off the boards while he takes the strain
const LOOSE := 5.0

@export var stage: TakeStage
## seconds
@export var waits := 0.45
## tiles, more than he can get over from a head and a wall
@export_range(1, 24) var height := 14

var _counted := 0
var _risen := 0.0

@onready var _shape: CollisionShape2D = $Shape
@onready var _rod: Sprite2D = $Rod
@onready var _rope: Sprite2D = $Rope
@onready var _hand: Sprite2D = $Hand


func _ready() -> void:
	process_physics_priority = 5
	var box := RectangleShape2D.new()
	box.size = Vector2(height * TILE, 4.0)
	_shape.shape = box
	_shape.position = Vector2(0.0, -height * TILE / 2.0)
	_rod.offset.y = -height * TILE
	_rod.region_rect = Rect2(0.0, _rod.texture.get_height() - height * TILE, _rod.texture.get_width(), height * TILE)
	_rope.region_rect.size.y = height * TILE + _hand.position.y
	_rope.position.y = -height * TILE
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
	_pull()


func _physics_process(delta: float) -> void:
	if is_up():
		if _risen < 1.0:
			_risen = minf(_risen + delta / RISES, 1.0)
			_pull()
		return
	if _counted == 0 and not _is_waited_for():
		return
	_counted += 1
	_pull()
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


func _pull() -> void:
	var up := maxf(LOOSE * minf(float(_counted) / _due(), 1.0), _risen * (height * TILE - 40.0))
	_rod.position.y = -roundf(up)
	_rope.region_rect.position.y = -roundf(up)
	_hand.frame = 2 if is_up() else mini(_counted, 1)
