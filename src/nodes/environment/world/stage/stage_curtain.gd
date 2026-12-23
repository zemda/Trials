class_name StageCurtain
extends StageCut
## The big cloth over the stage: it comes down, swings out after it has landed and sleeps when it is still.

const COLUMNS := 17
const ROWS := 11
## px/s² while it hangs and while it comes down
const HANGS := Vector2(0.0, 1700.0)
const FALLS := Vector2(0.0, 4200.0)
## px of it that lie on the floor
const SPARE := 4.0
const STILL := 0.03
## ticks without motion until it sleeps
const PATIENCE := 20

@export var texture: Texture2D
## px it is wide, its left end is the origin
@export var width := 1008.0
## px from the bar it hangs on to its end
@export var length := 392.0
## px from the origin to the floor
@export var drop := 370.0
## px of its hem in sight when it is up
@export var hem := 40.0
@export var falls_in := 0.42
@export var rises_in := 0.6
## px/s the air under it blows it sideways when it lands
@export var billow := 120.0
## light at the bar and at the floor, the footlights stand below
@export var light := Vector2(0.34, 1.1)

var _body := VerletBody.new()
var _before := PackedVector2Array()
var _points := PackedVector2Array()
var _uvs := PackedVector2Array()
var _colors := PackedColorArray()
var _triangles := PackedInt32Array()
var _down := 0.0
var _wants := 0.0
var _still := 0


func _ready() -> void:
	for c in COLUMNS:
		for r in ROWS + 1:
			var i := _body.add_point(Vector2(_column(c), _bar() + length * r / ROWS))
			_uvs.append(Vector2(c / float(COLUMNS - 1), r / float(ROWS)))
			if r == 0:
				_body.pinned[i] = 1
			else:
				_body.link(i - 1, i)
			if c > 0 and r > 0:
				_triangles.append_array(PackedInt32Array([i - 1, i, i - ROWS - 1, i - 1, i - ROWS - 1, i - ROWS - 2]))
	for c in range(1, COLUMNS):
		_body.tie(_at(c - 1, ROWS), _at(c, ROWS), _column(1) * 1.1)
	_body.keep = 0.975
	_body.iterations = 3
	_before = _body.points.duplicate()
	_points = _before.duplicate()
	_colors.resize(_points.size())
	_wake()


func fall() -> void:
	_wants = 1.0
	_wake()
	fell.emit()


func rise() -> void:
	_wants = 0.0
	_wake()
	rose.emit()


## up at once, nobody waits for it
func open() -> void:
	_be(0.0)


func close() -> void:
	_be(1.0)


func is_closed() -> bool:
	return _down >= 1.0


func _physics_process(delta: float) -> void:
	for i in _before.size():
		_before[i] = _body.points[i]
	var was := _down
	_down = move_toward(_down, _wants, delta / (falls_in if _wants > _down else rises_in))
	var bar := _bar()
	for c in COLUMNS:
		_body.points[_at(c, 0)].y = bar
	_body.step(FALLS if _wants > _down else HANGS, delta)
	var moved := _lie_on_the_floor()
	if was < 1.0 and _down >= 1.0:
		_blow()
		landed.emit()
	_still = _still + 1 if moved < STILL and _down == _wants else 0
	if _still > PATIENCE:
		set_physics_process(false)


func _process(_delta: float) -> void:
	var fraction := Engine.get_physics_interpolation_fraction()
	for i in _points.size():
		_points[i] = _before[i].lerp(_body.points[i], fraction)
	queue_redraw()
	if not is_physics_processing():
		set_process(false)


func _draw() -> void:
	var gap := width / (COLUMNS - 1)
	for c in COLUMNS:
		for r in ROWS + 1:
			var i := _at(c, r)
			var near := _points[_at(maxi(c - 1, 0), r)].x
			var far := _points[_at(mini(c + 1, COLUMNS - 1), r)].x
			var gathered := (far - near) / (gap * (1.0 if c == 0 or c == COLUMNS - 1 else 2.0)) - 1.0
			var lean := (_points[i].x - _points[_at(c, maxi(r - 1, 0))].x) / (length / ROWS)
			var shade := lerpf(light.x, light.y, clampf(_points[i].y / drop, 0.0, 1.0)) * clampf(1.0 + gathered * 1.6 - lean * 1.1, 0.35, 1.7)
			_colors[i] = Color(shade, shade, shade)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _triangles, _points, _colors, _uvs, PackedInt32Array(), PackedFloat32Array(), texture.get_rid())


func _lie_on_the_floor() -> float:
	var moved := 0.0
	for i in _before.size():
		if _body.points[i].y > drop:
			_body.points[i].y = drop
			_body.previous[i] = _body.previous[i].lerp(_body.points[i], 0.4)
		moved = maxf(moved, _before[i].distance_squared_to(_body.points[i]))
	return moved


func _blow() -> void:
	var step := 1.0 / Engine.physics_ticks_per_second
	for c in COLUMNS:
		var side := 2.0 * c / (COLUMNS - 1) - 1.0
		for r in range(1, ROWS + 1):
			var low := r / float(ROWS)
			_body.push(_at(c, r), Vector2(side * 0.8 + sin(c * 1.9) * 0.6, -0.1) * billow * low * low, step)


func _be(down: float) -> void:
	_down = down
	_wants = down
	for c in COLUMNS:
		for r in ROWS + 1:
			var i := _at(c, r)
			_body.points[i] = Vector2(_column(c), minf(_bar() + length * r / ROWS, drop))
			_body.previous[i] = _body.points[i]
			_before[i] = _body.points[i]
	_wake()


func _wake() -> void:
	_still = 0
	set_physics_process(true)
	set_process(true)


## where the bar is now: it drops like a weight and is drawn up gently
func _bar() -> float:
	var way := _down * _down if _wants > 0.0 else smoothstep(0.0, 1.0, _down)
	return lerpf(hem, drop + SPARE, way) - length


func _column(c: int) -> float:
	return width * c / (COLUMNS - 1)


func _at(c: int, r: int) -> int:
	return c * (ROWS + 1) + r
