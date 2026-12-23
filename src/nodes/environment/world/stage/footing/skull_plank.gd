class_name SkullPlank
extends StageFloor
## carries as many as it has skulls, with one more on it it breaks. whole again each round

signal creaked
signal broke

const SAGS := 5.0
## px of each half that splinter
const TORN := 12.0
## texels of the drawings for one px, and of one skull
const FINE := 2.0
const SKULL := Vector2(80.0, 94.0)
## rad/s² and px/s²
const SWINGS := 9.0
const DROPS := 420.0
const FALLS_FOR := 0.8

@export_range(1, 4) var skulls := 1
## seconds one too many may stand on it
@export var gives_after := 0.25

var _strained := 0
var _fallen_for := 0.0

# no canvas item above them, so they still fall when it is gone
@onready var _left: Node2D = $Halves/Left
@onready var _right: Node2D = $Halves/Right
@onready var _left_board: Sprite2D = $Halves/Left/Board
@onready var _right_board: Sprite2D = $Halves/Right/Board
@onready var _left_break: Sprite2D = $Halves/Left/Break
@onready var _right_break: Sprite2D = $Halves/Right/Break
@onready var _skulls: Sprite2D = $Halves/Left/Skulls


func _ready() -> void:
	super()
	_left_break.position.x = _half() - TORN
	_right_break.position.x = -_half() - TORN / 2.0
	_skulls.region_rect.size.x = SKULL.x * skulls
	visibility_changed.connect(_on_visibility_changed)
	_lie()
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


func _process(delta: float) -> void:
	_fallen_for += delta
	var turned := atan2(SAGS, _half()) + SWINGS * 0.5 * _fallen_for * _fallen_for
	var down := Vector2(0.0, DROPS * 0.5 * _fallen_for * _fallen_for)
	_place(minf(turned, PI * 0.5), down)
	if _fallen_for > FALLS_FOR:
		_left.hide()
		_right.hide()
		set_process(false)


func _strain(ticks: int) -> void:
	if ticks == _strained:
		return
	_strained = ticks
	_bend()


func _on_visibility_changed() -> void:
	if visible:
		_lie()
	else:
		_fallen_for = 0.0
		set_process(true)


func _lie() -> void:
	set_process(false)
	_left.show()
	_right.show()
	_bend()


func _bend() -> void:
	var share := minf(_strained / (gives_after * Engine.physics_ticks_per_second), 1.0)
	var is_torn := share > 0.0
	var holds := _half() - (TORN if is_torn else 0.0)
	_left_board.region_rect.size.x = holds * FINE
	_right_board.region_rect.position.x = (length * TILE - holds) * FINE
	_right_board.region_rect.size.x = holds * FINE
	_right_board.position.x = -holds
	_left_break.visible = is_torn
	_right_break.visible = is_torn
	_skulls.region_rect.position.y = SKULL.y if is_torn else 0.0
	_place(atan2(SAGS * share, _half()), Vector2.ZERO)


func _place(turned: float, down: Vector2) -> void:
	_left.global_position = global_position + down
	_right.global_position = global_position + down + Vector2(length * TILE, 0.0)
	_left.rotation = turned
	_right.rotation = -turned


func _half() -> float:
	return length * TILE / 2.0
