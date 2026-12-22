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
var _breath: TextureRect
var _haze: ColorRect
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
	_breath = $Column/Breath
	_breath.texture = MapKit.texture_for(self, &"vent_breath", _breath.texture)
	_breath.position = -_column.size * 0.5
	_breath.size = _column.size
	_breath.set_instance_shader_parameter(&"extent", _column.size)
	_breath.set_instance_shader_parameter(&"scald", scald_tiles * TILE)
	_haze = $Haze
	_haze.position = Vector2(-half, -LIP - TILE)
	_haze.size = Vector2(width * TILE, TILE)
	_haze.color = Color(heat_tint * 0.4, 0.3)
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
	_plume.modulate = MapKit.dust_of(self)
	_plume.z_index = _breath.z_index - 1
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
	var heat := _heat()
	art.position = Vector2.ZERO
	art.modulate = Color.WHITE.lerp(heat_tint, heat)
	_state().pose()
	_hiss.emitting = state == Stage.WARN
	_plume.emitting = state == Stage.ERUPT
	_haze.visible = state == Stage.WARN
	_haze.modulate.a = heat
	_breath.visible = state in [Stage.ERUPT, Stage.COOL]
	_breath.set_instance_shader_parameter(&"heat", heat)
