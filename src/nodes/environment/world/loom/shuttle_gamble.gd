class_name ShuttleGamble
extends Gamble
## an empty shuttle that lies open beside the way: the next clack shoots it, two lamps show where to

## px from it to each sign, and to its own tips
const ASIDE := 30.0
const TIP := Vector2(25.0, -8.0)
## px from which it notices him, px it jerks then, and px the threads swing
const NOTICES := 96.0
const JERK := 7.0
const SWING := 4.0
const SETTLES := 0.7

@export var clock: WarpClock
## seconds it gives him at least, else it waits for the clack after
@export var shortest := 0.7

var _has_noticed := false
var _stir: Tween

@onready var _back_lamp: Sprite2D = $BackLamp
@onready var _ahead_lamp: Sprite2D = $AheadLamp
@onready var _hull: Sprite2D = $Hull
@onready var _light: Sprite2D = $Hull/Lit
@onready var _cue: SoundCue = $Cue


func _ready() -> void:
	super()
	var forward := signf(ahead.x)
	var ground := mouth.y * TILE / 4.0
	_hull.position.y = ground
	_back_lamp.position = Vector2(-forward * ASIDE, ground)
	_ahead_lamp.position = Vector2(forward * ASIDE, ground)
	for lamp: Sprite2D in [_back_lamp, _ahead_lamp]:
		lamp.flip_h = forward < 0.0
		(lamp.get_child(0) as Sprite2D).flip_h = lamp.flip_h
	_jerk(0.0)


func _physics_process(delta: float) -> void:
	super(delta)
	if _show == null:
		var away := (_player.global_position - global_position).abs()
		_notice(maxf(away.x, away.y) < NOTICES)


## it jerks in its box and there is light in it as long as he is near
func _notice(is_near: bool) -> void:
	if _has_noticed == is_near:
		return
	_has_noticed = is_near
	if _stir != null:
		_stir.kill()
	_stir = create_tween().set_parallel()
	_stir.tween_property(_light, ^"modulate:a", float(is_near), 0.12 if is_near else 0.6)
	if is_near:
		_cue.say(&"box")
		_stir.tween_method(_jerk, 1.0, 0.0, SETTLES)


func _jerk(left: float) -> void:
	_hull.position.x = signf(ahead.x) * JERK * left * left * sin(TAU * 2.5 * (1.0 - left))
	_pull(_behind as ThreadWay, left)
	_pull(_ahead as ThreadWay, left)


func _pull(way: ThreadWay, left: float) -> void:
	way.tip = _hull.position + TIP * Vector2(way.side(), 1.0)
	way.swing = SWING * left * left * sin(TAU * 8.0 * left)


func _play() -> void:
	var left := clock.seconds_to_clack()
	while left < shortest:
		left += clock.beat
	fuse = left
	_is_lucky = randf() < chance
	super()


func _throw(way: GambleWay) -> void:
	super(way)
	_notice(false)


func _point(lean: float) -> void:
	_glow(_back_lamp, -lean)
	_glow(_ahead_lamp, lean)


func _glow(lamp: Sprite2D, share: float) -> void:
	(lamp.get_child(0) as Sprite2D).self_modulate.a = clampf(share * 4.0, 0.0, 1.0)
