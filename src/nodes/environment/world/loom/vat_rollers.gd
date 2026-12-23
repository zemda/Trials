class_name VatRollers
extends Hauler
## The last way out of the dye: who comes to them from the right is drawn in, runs along the cloth as a flat bump and lands on the other side. No key helps and nothing hurts him on the way.

enum Phase { WAITS, DRAWN, FLAT, OUT }

## radius of a roller, px
const ROUND := 32.0
const STEP := 3.0
## px over which the cloth thins out at its end
const FRAYS := 14.0

## px/s he goes through them
@export var speed := 105.0
## px from the middle: they catch him, he is under the cloth, he comes out of it
@export var catches := 30.0
@export var under := 10.0
@export var out := -50.0
## px he goes on by himself, and seconds until he is free if nothing waits for him there
@export var goes_on := 26.0
@export var frees := 1.0
## px, the cloth on the floor
@export var from := -94.0
@export var to := 78.0
@export var thick := 3.0
@export var bump := Vector2(17.0, 8.0)

var _phase := Phase.WAITS
var _time := 0.0
var _top := PackedVector2Array()
var _band := PackedVector2Array()
var _rests := 0.0

@onready var _player: Player = GameManager.get_player()
@onready var _web: Polygon2D = $Web
@onready var _edge: Line2D = $Web/Edge
@onready var _upper: Node2D = $Upper
@onready var _cue: SoundCue = $Cue
@onready var _drops: CPUParticles2D = $Drops


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	_rests = _upper.position.y
	var steps := ceili((to - from) / STEP)
	_top.resize(steps + 1)
	_band.resize((steps + 1) * 2)
	_lay(INF)


func reset() -> void:
	_phase = Phase.WAITS
	_lay(INF)


func _physics_process(_delta: float) -> void:
	if _phase != Phase.WAITS or not can_haul(_player):
		return
	var at := to_local(_player.global_position)
	if at.x > 0.0 and at.x <= catches and at.y > -ROUND * 2.0 and at.y < 0.0:
		_take()


func is_pulling() -> bool:
	return _phase != Phase.WAITS


func pull(delta: float) -> Vector2:
	var x := to_local(_player.global_position).x
	match _phase:
		Phase.DRAWN:
			if x <= under:
				_phase = Phase.FLAT
				_player.hide()
				_drops.restart()
				_cue.say(&"gush", 0.35)
		Phase.FLAT:
			_lay(x)
			if x <= out:
				_phase = Phase.OUT
				_time = 0.0
				_player.show()
				_lay(INF)
				_cue.say_at(_player.global_position, &"flap")
		Phase.OUT:
			_time += delta
			if _time >= frees:
				_phase = Phase.WAITS
			if x <= out - goes_on:
				return Vector2.ZERO
	return Vector2(-speed, 40.0)


func let_go() -> void:
	# behind them the way out has him, it keeps him safe itself
	if _phase != Phase.OUT:
		_player.untouchable = false
	_phase = Phase.WAITS
	_player.abilities.suppress(false)
	_player.show()


func _take() -> void:
	_phase = Phase.DRAWN
	haul(_player)
	_player.set_untouchable(true)
	_player.abilities.suppress(true)
	_cue.say_at(_player.global_position, &"pull")


## the cloth over the floor and the lower roller, with him under it at x
func _lay(x: float) -> void:
	var last := _top.size() - 1
	for i in last + 1:
		var at := minf(from + i * STEP, to)
		var ground := 0.0
		if absf(at) < ROUND:
			ground = minf($Lower.position.y - sqrt(ROUND * ROUND - at * at), 0.0)
		var swell := 0.0
		if absf(at - x) < bump.x:
			swell = bump.y * (0.5 + 0.5 * cos((at - x) / bump.x * PI))
		_top[i] = Vector2(at, roundf(ground - thick * minf((to - at) / FRAYS, 1.0) - swell))
		_band[i] = _top[i]
		_band[_band.size() - 1 - i] = Vector2(at, ground)
	_web.polygon = _band
	_edge.points = _top
	_upper.position.y = _rests - 4.0 * smoothstep(bump.x * 1.6, 0.0, absf(x))
