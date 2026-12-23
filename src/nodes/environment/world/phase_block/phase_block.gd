class_name PhaseBlock
extends StaticBody2D

enum State { GHOST, WAITING, SOLID }
enum Look { SOLID, GHOST, WAITING, HOLLOW, FLASH, RISE }

const GROUP := &"phase_blocks"
const TILE := 16.0
const BODY_MASK := 10
const OVERLAP_INSET := 1.0
const COLLAPSE_TICKS := 3
const SNAP_TICKS := 2
const ACCENT := [Color("ffb000"), Color("18d4ff")]
const ART := "res://assets/sprites/world/phase_block/%s_%s.svg"
const LOOK_KEYS := ["solid", "ghost", "waiting", "hollow", "flash", "rise"]
const GROUP_KEYS := ["a", "b"]
const PATCH := 8

## 0 is group A, 1 is group B
@export_range(0, 1) var group: int = 0
## the binding that decides when the block is solid, created next to the block when the level has none
@export var binding_script: GDScript = PhaseController
## Size in tiles
@export var cells: Vector2i = Vector2i.ONE

var _state := State.GHOST
var _anim_left := 0
var _warn := false
var _art: NinePatchRect
var _skin: Array[Texture2D] = []
var _query: PhysicsShapeQueryParameters2D
var _particles: CPUParticles2D


func _init() -> void:
	collision_layer = 0
	collision_mask = 0
	process_physics_priority = 1000
	set_physics_process(false)


func _ready() -> void:
	add_child(PhaseBlockReplayTrack.new())
	var size := Vector2(cells) * TILE
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = size
	shape.shape = rectangle
	add_child(shape)
	_art = NinePatchRect.new()
	_art.position = -size / 2.0
	_art.size = size
	for side in ["left", "right", "top", "bottom"]:
		_art.set("patch_margin_" + side, PATCH)
	_art.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE
	_art.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE
	add_child(_art)
	MapKit.dress_fill(_art)
	var variant: String = GROUP_KEYS[group]
	if group == 1 and cells.y > cells.x:
		variant += "_v"
	for key: String in LOOK_KEYS:
		_skin.append(load(ART % [key, variant]))
	var inner := RectangleShape2D.new()
	inner.size = size - Vector2.ONE * OVERLAP_INSET * 2.0
	_query = PhysicsShapeQueryParameters2D.new()
	_query.shape = inner
	_query.collision_mask = BODY_MASK
	_query.collide_with_areas = false
	add_to_group(GROUP)
	_refresh()
	PhaseBinding.attach(self)


func is_solid() -> bool:
	return _state == State.SOLID


func is_waiting() -> bool:
	return _state == State.WAITING


func apply(solid_group: int, instant: bool = false) -> void:
	if solid_group == group:
		_want_solid(instant)
	else:
		_want_ghost(instant)


func set_skin(skin: Array[Texture2D]) -> void:
	_skin = skin
	_refresh()


func look_texture(look: Look) -> Texture2D:
	return _skin[look]


func set_warn(on: bool) -> void:
	if _warn == on:
		return
	_warn = on
	_refresh()


func burst() -> void:
	if _particles == null:
		_particles = _make_particles()
		add_child(_particles)
	_particles.restart()


func overlaps_body() -> bool:
	_query.transform = global_transform
	return not get_world_2d().direct_space_state.intersect_shape(_query, 1).is_empty()


func _want_solid(instant: bool) -> void:
	if is_solid():
		return
	if overlaps_body():
		_state = State.WAITING
		set_physics_process(true)
		_refresh()
		return
	_make_solid(instant)


func _want_ghost(instant: bool) -> void:
	var was_solid := is_solid()
	_state = State.GHOST
	_warn = false
	if not was_solid:
		if _anim_left == 0:
			set_physics_process(false)
		_refresh()
		return
	collision_layer = 0
	_anim_left = 0 if instant else COLLAPSE_TICKS
	set_physics_process(_anim_left > 0)
	_refresh()


func _make_solid(instant: bool) -> void:
	_state = State.SOLID
	_warn = false
	collision_layer = 1
	_anim_left = 0 if instant else SNAP_TICKS
	set_physics_process(_anim_left > 0)
	_refresh()


func _physics_process(_delta: float) -> void:
	if is_waiting():
		if not overlaps_body():
			_make_solid(false)
		return
	if _anim_left > 0:
		_anim_left -= 1
		if _anim_left == 0:
			set_physics_process(false)
			_refresh()


func _refresh() -> void:
	var look := Look.GHOST
	if _anim_left > 0:
		look = Look.FLASH if is_solid() else Look.HOLLOW
	elif is_waiting():
		look = Look.WAITING
	elif _warn:
		look = Look.HOLLOW if is_solid() else Look.RISE
	elif is_solid():
		look = Look.SOLID
	_art.texture = _skin[look]


func _make_particles() -> CPUParticles2D:
	var size := Vector2(cells) * TILE
	var burst_particles := CPUParticles2D.new()
	burst_particles.one_shot = true
	burst_particles.emitting = false
	burst_particles.explosiveness = 1.0
	burst_particles.amount = clampi(cells.x * cells.y * 3, 4, 14)
	burst_particles.lifetime = 0.25
	burst_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	burst_particles.emission_rect_extents = size / 2.0
	burst_particles.direction = Vector2.UP
	burst_particles.spread = 180.0
	burst_particles.gravity = Vector2(0.0, 120.0)
	burst_particles.initial_velocity_min = 15.0
	burst_particles.initial_velocity_max = 45.0
	burst_particles.scale_amount_min = 1.0
	burst_particles.scale_amount_max = 1.5
	burst_particles.color = ACCENT[group]
	burst_particles.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return burst_particles
