class_name TakePuppet
extends AnimatableBody2D
## Plays a take: let down on its strings it does what he did, then it is pulled up. The cast says when.

## the strings take his weight
signal was_caught
## where he stood there is nothing now, it hangs limp and the house laughs
signal lost_floor
signal jumped
signal landed

## he can stand on its head, this high over its place
const TOP := -33.0
const FEET := 3.0
## px beside its middle he still stands on it
const HALF_HEAD := 18.0
## seconds it hangs over its place before it begins
const SETTLES := 0.12
const UP := Vector2(0.0, -330.0)
## his feet, and how many ticks they may find nothing
const SOLES := Vector2(14.0, 16.0)
const FORGIVES := 6
## share of its part after which the stage has turned
const ROUND_BY := 0.65

## what it is cut from, one for each on a stage
@export var wood: ShaderMaterial
## seconds to come down and to go up
@export var comes_in := 0.8
@export var goes_in := 0.45
## seconds it stands there after its part and stays away before the next time
@export var stays := 0.35
@export var pauses := 0.25
## seconds it lies under him before it lets him down to the floor, 0 as long as he likes
@export var bears := 0.0
## seconds the strings hold it in the air when he lands on it
@export var holds := 0.5
## off where it goes over what holds nobody else
@export var needs_floor := true
@export_flags_2d_physics var floor_mask := 1137
## radians the stage has yet to turn when it begins, so it comes out of the depth
@export var comes_round := 0.0
## px over its way the hand carries it back to its beginning, 0 draws it up
@export var carried_over := 0.0

@onready var figure: PuppetFigure = $Figure
@onready var _shape: CollisionShape2D = $CollisionShape2D
@onready var _fsm: FSM = $FSM

var part: RecordingPart
## of the round
var tick := 0
## another one stands on it, so it stays
var is_stood_on := false
## he stands on it or is in a jump from there over it
var has_him := false
## x the stage turns about
var middle := 0.0
## px behind the play plane
var behind := 0.0
## held by the hand alone
var is_held := true

var _was_caught := false
var _floorless := 0
var _soles := PhysicsShapeQueryParameters2D.new()
## the costumes of its part, as its tracks go
var _worn: Array[Costume] = []
var _held := 0.0
var _was_in_air := false


func _ready() -> void:
	if wood != null:
		figure.carve(wood)
	var box := RectangleShape2D.new()
	box.size = SOLES
	_soles.shape = box
	_soles.collision_mask = floor_mask
	_soles.exclude = [get_rid()]
	_fsm.set_host(self)


## the spot it stands on
func soles() -> Vector2:
	return global_position + Vector2(0.0, FEET)


func play(to: int, delta: float) -> void:
	tick = to
	_look_for_him(GameManager.get_player())
	_fsm.step(delta)


func learn(new_part: RecordingPart) -> void:
	part = new_part
	_worn.clear()
	if part != null:
		for track in part.tracks:
			_worn.append(LevelManager.of(self).get_node(track.path) as Costume)


func wears(costume: Costume) -> bool:
	return costume in _worn


## what it has on now, null when nothing
func costume() -> Costume:
	for i in _worn.size():
		var since := sample() - part.tracks[i].first
		if since >= 0 and since < part.tracks[i].size():
			return _worn[i]
	return null


func knows_a_take() -> bool:
	return part != null


func start_over() -> void:
	_was_caught = false
	_held = 0.0
	_floorless = 0
	_fsm.change_state_to_default()


func begins() -> int:
	return roundi(part.start / part.interval)


func sample() -> int:
	return clampi(tick - begins(), 0, part.samples - 1)


## the tick it is let down in
func comes_at() -> int:
	return begins() - roundi((comes_in + SETTLES) / part.interval)


func sets_out_at() -> int:
	return comes_at() - roundi(pauses / part.interval)


func has_played() -> bool:
	return part == null or _fsm.current_state == _fsm.default_state and tick >= begins()


func is_on_its_feet() -> bool:
	return part != null and not is_held and not is_in_air(sample())


## which way it looks, -1 or 1
func looks() -> int:
	return -1 if part.player.is_flipped_at(sample()) else 1


func begins_at() -> Vector2:
	return _on_the_stage(0)


## where to look for it, its first place while it is away
func shown_at() -> Vector2:
	return global_position if figure.visible else begins_at()


func show_sample(is_first := false) -> void:
	is_held = false
	global_position = _on_the_stage(sample())
	_stand_behind(_depth_at(sample()))
	figure.act(part.player, sample(), global_position, is_first)
	var is_up := is_in_air(sample())
	if is_up != _was_in_air and not is_first:
		(jumped if is_up else landed).emit()
	_was_in_air = is_up
	figure.wear(costume(), looks() < 0)


func hang(high: Vector2) -> void:
	figure.hang(begins_at() + high)


## before it plays
func let_down(high: Vector2) -> void:
	is_held = true
	global_position = begins_at()
	_stand_behind(_depth_at(0))
	figure.pull(begins_at() + figure.hangs_from + high)


## way goes from 0 to 1
func leave(from: Vector2, way: float) -> void:
	is_held = true
	if carried_over == 0.0:
		figure.pull(from + UP * way * way)
		return
	_stand_behind(_depth_at(0) * smoothstep(0.5, 1.0, way))
	var high := carried_over * smoothstep(0.0, 0.22, way) - UP.y * smoothstep(0.7, 1.0, way)
	figure.pull(from.lerp(begins_at() + figure.hangs_from, smoothstep(0.0, 1.0, way)) + Vector2.UP * high)


func carries_nobody() -> void:
	_shape.set_deferred(&"disabled", true)


func can_carry() -> void:
	_shape.set_deferred(&"disabled", false)


func is_in_air(at: int) -> bool:
	return part.player.figure_at(at) & RigStateCodec.BIT_FLOOR == 0


func carries(player: Player) -> bool:
	return player.is_on_floor() and is_under(player.global_position)


func _look_for_him(player: Player) -> void:
	if carries(player):
		has_him = true
	elif player.is_on_floor() or player.is_dead or player.is_hooked() or player.is_attached_to_rope:
		has_him = false
	else:
		var away := player.global_position - global_position
		has_him = has_him and absf(away.x) < HALF_HEAD and away.y < TOP + HALF_HEAD


func is_under(place: Vector2) -> bool:
	var away := place - global_position
	return absf(away.y + FEET - TOP) < 8.0 and absf(away.x) < HALF_HEAD


func has_lost_floor() -> bool:
	if not needs_floor or is_in_air(sample()):
		_floorless = 0
		return false
	_soles.transform.origin = global_position + Vector2(0.0, FEET + SOLES.y / 2.0 - 4.0)
	var is_there := not get_world_2d().direct_space_state.intersect_shape(_soles, 1).is_empty()
	_floorless = 0 if is_there else _floorless + 1
	return _floorless > FORGIVES


## what it plays in may kill at a touch
func strikes(player: Player) -> bool:
	var worn := costume() if part != null and not is_held else null
	if worn == null or not worn.strikes.has_area():
		return false
	var blow := worn.strikes
	if looks() < 0:
		blow.position.x = -blow.end.x
	return Rect2(global_position + blow.position, blow.size).intersects(player.body_rect())


## true while the strings hold it because he came down on it in the air
func catches(player: Player, delta: float) -> bool:
	if part == null or is_held or not carries(player):
		_held = 0.0
		return false
	_held = maxf(_held - delta, 0.0)
	if not is_in_air(sample()):
		_was_caught = false
	elif not _was_caught and part.player.step_from(sample()).y >= 0.0:
		_was_caught = true
		_held = holds
		was_caught.emit()
	return _held > 0.0


func _turn_at(at: int) -> float:
	return comes_round * (1.0 - smoothstep(0.0, ROUND_BY, float(at) / part.samples))


func _on_the_stage(at: int) -> Vector2:
	var place := part.player.place_at(at)
	return Vector2(middle + (place.x - middle) * cos(_turn_at(at)), place.y)


func _depth_at(at: int) -> float:
	return (part.player.place_at(at).x - middle) * sin(_turn_at(at))


func _stand_behind(px: float) -> void:
	behind = px
	figure.size = HousePainter.size_at(px)
