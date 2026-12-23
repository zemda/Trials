class_name HoundWire
extends Path2D

## px of the wire over which they come out of the arch and go into it
const DARK := 24.0

@export var hound: PackedScene
@export_range(1, 12) var count := 2
## px of the curve, the curve is where their backs go
@export var apart := 112.0
## px of the curve where the first one hangs at the start, the others behind it, below 0 they wait in the arch
@export var first := 224.0
## px of the curve where they come out of the dark, nobody meets one before it
@export var comes_out := 0.0
@export var speed := 208.0
## whoever leaves the far end comes in again behind the last one
@export var ring := true
## px before the far end where the first one waits if they do not go round
@export var halt := 0.0
## there it hangs by its paws on the edge of a step
@export var climbs := false
## local px, he has to be in it or nothing moves
@export var beat := Rect2(-512.0, -256.0, 1024.0, 512.0)
## his weight alone does not hold it, it takes him along unless he looks up the wire
@export var rides := false
## px before either end of a ring its back carries nobody, it shakes him off there
@export var sheds := 16.0
@export_group("Chase")
## px of the curve: up to here they wait for him and keep off him, once he stands on the ground past it they bite. 0: never
@export var bank := 0.0
## px they stay behind him until then
@export var keeps := 112.0

var _gaze: PlayerGaze
var _player: Player
var _hounds: Array[StoneHound] = []
var _queue: Array[StoneHound] = []
var _stirring := false
var _landed := false

@onready var _wire: Line2D = $Wire
@onready var _mouth: Node2D = $Mouth
@onready var _far_mouth: Node2D = $FarMouth


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	process_physics_priority = -20


func _ready() -> void:
	_gaze = PlayerGaze.of(self)
	_player = GameManager.get_player()
	_wire.points = curve.get_baked_points()
	_mouth.position = curve.sample_baked(0.0)
	_far_mouth.position = curve.sample_baked(curve.get_baked_length())
	for i in count:
		var one := hound.instantiate() as StoneHound
		add_child(one)
		_hounds.append(one)
	reset.call_deferred()


func _physics_process(delta: float) -> void:
	var body := _player.body_rect()
	if not _is_awake(body):
		if _stirring:
			_stirring = false
			for one in _queue:
				one.follow(0.0)
		return
	_stirring = true
	var at := curve.get_closest_offset(to_local(body.get_center())) if bank > 0.0 else 0.0
	var past := _is_over(at)
	var length := curve.get_baked_length()
	var limit := INF if ring else length - halt
	for one in _queue:
		var in_world := _is_there(one, length)
		var seen := in_world and (_gaze.holds(one.global_position) or one.carries(_player) and (not rides or _gaze.side * one.heading < 0.0))
		one.held = 1.0 if seen else maxf(one.held - delta / PlayerGaze.HOLDS, 0.0)
		var pace := 0.0
		if one.held == 0.0:
			var to := minf(one.along + speed * delta, limit)
			if past:
				# never through him
				if at < length:
					to = minf(to, at - one.jaws.get_center().x)
			elif bank > 0.0:
				to = minf(to, bank)
				if one.global_position.x < body.get_center().x:
					to = minf(to, at - keeps)
			if to > one.along:
				pace = (to - one.along) / delta
				one.along = to
				_place(one, length)
		one.follow(pace)
		if ring and one.along > length - sheds * 4.0 and one.carries(_player):
			one.shake_off()
		if past and one.held == 0.0 and one.bites(body):
			_player.die()
		limit = one.along - apart
	if ring and _queue[0].along >= length:
		_go_round(length)


## over the pit nothing bites, and as he lands they need as long as ever to stir
func _is_over(at: float) -> bool:
	if bank <= 0.0 or at <= bank:
		_landed = false
	elif not _landed and _player.is_on_floor() and not _queue.any(func(one: StoneHound) -> bool: return one.carries(_player)):
		_landed = true
		for one in _queue:
			one.held = 1.0
	return _landed


func _process(_delta: float) -> void:
	if not _is_awake(_player.body_rect()):
		return
	for one in _hounds:
		one.light(_gaze.eyes(), _gaze.holds(one.global_position))


func reset() -> void:
	var length := curve.get_baked_length()
	_queue = _hounds.duplicate()
	for i in count:
		var one := _queue[i]
		one.along = first - apart * i
		_place(one, length)
		one.hush()
		one.light(_gaze.eyes(), _gaze.holds(one.global_position))


func _is_awake(body: Rect2) -> bool:
	return beat.has_point(to_local(body.get_center()))


func _go_round(length: float) -> void:
	var one: StoneHound = _queue.pop_front()
	one.along = minf(_queue.back().along - apart, 0.0) if not _queue.is_empty() else 0.0
	_queue.append(one)
	_place(one, length)
	one.reset_physics_interpolation()


func _place(one: StoneHound, length: float) -> void:
	var there := _is_there(one, length)
	var frame := curve.sample_baked_with_rotation(clampf(one.along, 0.0, length))
	one.put(frame.origin, frame.x.x, there, there and (not ring or one.along >= sheds and one.along <= length - sheds))
	one.fade(minf(one.along - comes_out, length - one.along) / DARK)
	one.climb(smoothstep(length - halt - DARK, length - halt, one.along) if climbs else 0.0)


func _is_there(one: StoneHound, length: float) -> bool:
	return one.along >= comes_out and one.along <= length
