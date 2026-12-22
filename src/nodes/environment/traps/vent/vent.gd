class_name Vent
extends Trap

enum Stage { IDLE, WARN, ERUPT, COOL }

const TILE: float = 16.0
const LIP: float = 4.0
const COOL_TICKS: int = 14
const SLAM_GROUP: StringName = &"slam_receivers"
const SURGE_TICKS: int = 8
const SLAM_REACH: float = 8.0

## column width in tiles
@export_range(1, 6) var width: int = 2
## column height in tiles above the grate
@export_range(2, 30) var height: int = 8
@export_range(1.0, 20.0) var period: float = 3.0
@export_range(0.0, 1.0) var phase: float = 0.0
@export_range(0.1, 2.0) var warn_time: float = 0.4
@export_range(0.2, 6.0) var erupt_time: float = 1.2
## tiles at the bottom of the column that scald
@export_range(0, 6) var scald_tiles: int = 2
## upward acceleration inside the column, px/s2
@export var lift: float = 3500.0

## the grate's tint at full heat, above 1 it glows
@export var heat_tint: Color = Color(2.6, 1.4, 0.7)

## upward speed it throws a player who slammed onto the grate while it hissed
@export_range(200.0, 1600.0) var slam_launch: float = 1000.0

var art: Node2D
var _column: VentColumn
var _smoke: ColorRect
var _hiss: CPUParticles2D
var _plume: CPUParticles2D
var _primed := false
var _surge_left := 0

var state: Stage:
	get:
		return _state().state_index as Stage


func _setup() -> void:
	art = $Art
	_column = $Column
	_column.lift = lift
	add_to_group(SLAM_GROUP)
	var half := width * TILE * 0.5
	_column.size = Vector2(width * TILE, height * TILE)
	_column.position = Vector2(0.0, -LIP - height * TILE * 0.5)
	_smoke = $Column/Smoke
	_smoke.position = -_column.size * 0.5
	_smoke.size = _column.size
	var strip: TextureRect = $Art/Grate
	strip.texture = $KitDress.texture(strip.texture)
	strip.position = Vector2(-half, -LIP)
	strip.size = Vector2(width * TILE, LIP)
	var scald := RectangleShape2D.new()
	scald.size = Vector2(width * TILE, scald_tiles * TILE)
	$Scald/CollisionShape2D.shape = scald
	$Scald/CollisionShape2D.position = Vector2(0.0, -LIP - scald.size.y * 0.5)
	var extents := Vector2(half * 0.8, 1.0)
	_hiss = _make_dust(5, 0.7, Vector2(14.0, 40.0), Vector2.UP, 25.0, Color(0.62, 0.6, 0.6, 0.7), extents)
	_plume = _make_dust(28, 0.9, Vector2(90.0, 260.0), Vector2.UP, 8.0, Color(0.78, 0.74, 0.72, 0.8), extents)
	for particles in [_hiss, _plume]:
		particles.one_shot = false
		particles.explosiveness = 0.0
		particles.position = Vector2(0.0, -LIP)
		add_child(particles)
	_hiss.damping_min = 0.0
	_hiss.damping_max = 10.0
	_plume.damping_min = 20.0
	_plume.damping_max = 60.0
	_plume.gravity = Vector2.ZERO
	_hiss.gravity = Vector2(0.0, -10.0)


func period_ticks() -> int:
	return maxi(1, roundi(period * Engine.physics_ticks_per_second))


func warn_ticks() -> int:
	return clampi(roundi(warn_time * Engine.physics_ticks_per_second), 1, period_ticks() - 2)


func erupt_ticks() -> int:
	return clampi(roundi(erupt_time * Engine.physics_ticks_per_second), 1, period_ticks() - warn_ticks() - 1)


func stage() -> int:
	var total := period_ticks()
	var at := (_tick + roundi(phase * total)) % total
	var erupts := warn_ticks()
	var cools := erupts + erupt_ticks()
	if at < erupts:
		return Stage.WARN
	if at < cools:
		return Stage.ERUPT
	if at < cools + COOL_TICKS:
		return Stage.COOL
	return Stage.IDLE


## a slam that lands on the grate while it hisses
func slammed(feet: Vector2) -> void:
	var offset := feet - global_position
	if state == Stage.WARN and absf(offset.x) <= width * TILE * 0.5 and absf(offset.y) <= SLAM_REACH:
		_primed = true


func _is_lethal() -> bool:
	return _state().is_lethal() and _surge_left == 0


func _reset_state() -> void:
	_column.blowing = false
	_primed = false
	_surge_left = 0
	super()


func _on_deactivated() -> void:
	reset()


func _step() -> void:
	super()
	_column.blowing = state == Stage.ERUPT
	if state == Stage.ERUPT and _primed:
		_launch_slammer()
	elif state != Stage.WARN:
		_primed = false
	_surge_left = maxi(_surge_left - 1, 0)


func _heat() -> float:
	return (_state() as VentState).heat()


func _launch_slammer() -> void:
	_primed = false
	var offset := _player.global_position - global_position
	if absf(offset.x) > width * TILE * 0.5 or offset.y < -(LIP + scald_tiles * TILE) or offset.y > LIP:
		return
	_surge_left = SURGE_TICKS
	_player.launch(Vector2(_player.velocity.x, -slam_launch))


func _apply_pose() -> void:
	if art == null:
		return
	art.position = Vector2.ZERO
	art.modulate = Color.WHITE.lerp(heat_tint, _heat())
	_state().pose()
	_hiss.emitting = state == Stage.WARN
	_plume.emitting = state == Stage.ERUPT
	_smoke.visible = state in [Stage.ERUPT, Stage.COOL]
	_smoke.modulate.a = _strength()
	queue_redraw()


func _strength() -> float:
	return 1.0 if state == Stage.ERUPT else 0.4


func _draw() -> void:
	if fsm == null or fsm.current_state == null:
		return
	var half := width * TILE * 0.5
	if state == Stage.WARN:
		var haze := Color(heat_tint.r * 0.4, heat_tint.g * 0.4, heat_tint.b * 0.4, 0.3 * _heat())
		draw_rect(Rect2(-half, -LIP - TILE, width * TILE, TILE), haze)
	if state not in [Stage.ERUPT, Stage.COOL]:
		return
	var fade := _strength()
	var top := -LIP - height * TILE
	var scald := -LIP - scald_tiles * TILE
	draw_rect(Rect2(-half, top, width * TILE, height * TILE), Color(0.8, 0.76, 0.74, 0.06 * fade))
	draw_rect(Rect2(-half, scald, width * TILE, scald_tiles * TILE), Color(0.95, 0.35, 0.12, 0.28 * fade))
	for i in width * 2:
		var x := -half + (i + 0.5) * TILE * 0.5
		var offset := fmod(float(_tick) * 4.0 + i * 37.0, 90.0)
		var y := -LIP - offset
		draw_line(Vector2(x, y), Vector2(x, maxf(top, y - 26.0)), Color(0.85, 0.8, 0.78, 0.22 * fade), 1.0)
