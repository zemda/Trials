class_name SpikePress
extends Node

## how far beside the face spikes still feel the blow
const BESIDE: float = 40.0
const DEEPEST_ART: float = 64.0
const BOUNCE_TICKS: int = 24
const BOUNCE_TEXELS: float = 4.5
const SHIVER_TICKS: int = 24
const SHIVER_TEXELS: float = 2.4


class Tooth:
	var springs: SprungSpikes
	var index: int
	## travel at which the face meets the tip and the floor
	var meets: float
	var floor_at: float
	var pressed := false
	var bounce := BOUNCE_TICKS


@export var crusher: Crusher
@export var splinters: CPUParticles2D

var _under: Array[Tooth] = []
var _beside: Array[Tooth] = []
var _down := Vector2.DOWN
var _home := Vector2.ZERO
var _travel: float = 0.0
var _travel_before: float = 0.0
var _shown: float = 0.0
var _shiver: int = SHIVER_TICKS
var _copies: Dictionary[Node, float] = {}
var _copy_travel: float = 0.0


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	_sleep()
	# the spikes pick their art and depth copies after this
	get_tree().physics_frame.connect(_find_spikes, CONNECT_ONE_SHOT)


func _find_spikes() -> void:
	_down = crusher.slam_direction()
	var across := _down.orthogonal()
	var half := crusher.pixel_size().x * 0.5
	_home = crusher.global_position + _down * crusher.pixel_size().y * 0.5
	for springs: SprungSpikes in get_tree().get_nodes_in_group(SprungSpikes.GROUP):
		var offset := springs.floor_point() - _home
		var ahead := offset.dot(_down)
		if springs.up().dot(_down) > -0.99 or ahead <= 0.0 or ahead > crusher.max_travel + DEEPEST_ART \
				or absf(offset.dot(across)) > half + BESIDE + DEEPEST_ART:
			continue
		springs.measure()
		for index in springs.teeth:
			var tooth := Tooth.new()
			tooth.springs = springs
			tooth.index = index
			tooth.floor_at = (springs.floor_point(index) - _home).dot(_down)
			var height := springs.height_between(index, _home - across * half, _home + across * half)
			# a tip just outside the face goes down with the rest
			var reach := across * (half + DEEPEST_ART)
			tooth.meets = tooth.floor_at - springs.height_between(index, _home - reach, _home + reach)
			if height > 0.0 and tooth.meets < crusher.max_travel:
				_under.append(tooth)
			elif absf((springs.floor_point(index) - _home).dot(across)) <= half + BESIDE:
				_beside.append(tooth)
	if _under.is_empty():
		queue_free()
		return
	crusher.slam_started.connect(_wake)
	crusher.slam_landed.connect(_strike)


func push_from(copy: Node, body_at: Vector2) -> void:
	var travel := (body_at - crusher.global_position).dot(_down)
	if _copies.get(copy, 0.0) == travel:
		return
	_copies[copy] = travel
	_pose_copies()


func release(copy: Node) -> void:
	if _copies.erase(copy):
		_pose_copies()


func reset() -> void:
	_sleep()
	_travel = 0.0
	_travel_before = 0.0
	_shiver = SHIVER_TICKS
	for tooth in _under:
		tooth.pressed = false
		tooth.bounce = BOUNCE_TICKS
	_pose(0.0)
	for tooth in _beside:
		tooth.springs.shake(tooth.index, 0)


func _physics_process(_delta: float) -> void:
	_travel_before = _travel
	_travel = (crusher.face_point() - _home).dot(_down)
	var moving := crusher.state != Crusher.State.IDLE or _travel > 0.001
	for tooth in _under:
		var pressed := _travel > tooth.meets
		if tooth.pressed and not pressed:
			tooth.bounce = 0
		tooth.pressed = pressed
		tooth.bounce = BOUNCE_TICKS if pressed else mini(tooth.bounce + 1, BOUNCE_TICKS)
		moving = moving or tooth.bounce < BOUNCE_TICKS
	# a neighbour can be beside another crusher too, so only its own shiver writes to it
	if _shiver < SHIVER_TICKS:
		_shiver += 1
		var shift := 0 if _shiver == SHIVER_TICKS else roundi(sin(_shiver * 2.4) * SHIVER_TEXELS * exp(-_shiver / 9.0))
		for tooth in _beside:
			tooth.springs.shake(tooth.index, shift)
		moving = true
	if not moving:
		_pose(_travel)
		_sleep()


# between ticks the face is drawn between them too
func _process(_delta: float) -> void:
	var fraction := Engine.get_physics_interpolation_fraction() if get_tree().physics_interpolation else 1.0
	_pose(lerpf(_travel_before, _travel, fraction))


func _pose(travel: float) -> void:
	_shown = travel
	for tooth in _under:
		var texel := tooth.springs.texel()
		var depth := minf(maxf(travel, _copy_travel), tooth.floor_at) - tooth.meets
		if depth > 0.0:
			tooth.springs.sink(tooth.index, ceili(depth / texel - 0.01))
			continue
		var age := float(tooth.bounce)
		var lift := 0.0
		if tooth.bounce < BOUNCE_TICKS:
			lift = BOUNCE_TEXELS * sin(age * 0.45) * exp(-age / 7.0)
		tooth.springs.sink(tooth.index, -mini(roundi(lift), floori(-depth / texel)))


# posed here and not in _process, the guide shows copies while the game is paused
func _pose_copies() -> void:
	_copy_travel = 0.0
	for travel: float in _copies.values():
		_copy_travel = maxf(_copy_travel, travel)
	_pose(_shown)


func _strike() -> void:
	if not _under.any(func(tooth: Tooth) -> bool: return crusher.travel > tooth.meets):
		return
	_shiver = 0
	splinters.global_position = _home + _down * crusher.travel
	splinters.global_rotation = crusher.global_rotation
	splinters.emission_rect_extents = Vector2(crusher.pixel_size().x * 0.5 + 2.0, 1.0)
	splinters.modulate = MapKit.dust_of(crusher)
	splinters.reset_physics_interpolation()
	# a fixed seed leaves the game's dice alone
	splinters.seed = crusher.slam_count
	splinters.restart()
	splinters.emitting = true


func _wake() -> void:
	_travel = (crusher.face_point() - _home).dot(_down)
	_travel_before = _travel
	set_process(true)
	set_physics_process(true)


func _sleep() -> void:
	set_process(false)
	set_physics_process(false)

