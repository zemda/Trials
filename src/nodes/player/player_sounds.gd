class_name PlayerSounds
extends Node2D

const GROUND := &"sounds_like_ground"
const TIMBER := &"timber"
const IMPALES := &"impales"
const DROWNS := &"drowns"
const RUN := 220.0
const SOFT_FALL := 120.0
# px between two steps of the old sprite, it has no feet that report them
const STRIDE := 44.0
const HARD_FALL := 560.0
const SLAM_FALL := 900.0
const SLIDE_FROM := 40.0
const SLIDE_FULL := 320.0
const AIR_FROM := 300.0
const SWING_FROM := 110.0
const AIR_SPAN := 420.0
const REACH := 900.0
const GROAN_PAUSE := 0.45

@export var rig: PlayerRig
@export var hook: GrapplingHook

var _on_ground := true
var _has_feet := true
var _walked := 0.0
var _was_dead := false
var _hangs := false
var _swing_side := 0.0
var _groan_left := 0.0

@onready var _player: Player = get_parent()
@onready var _slide: SoundLoop = $Slide
@onready var _glide: SoundLoop = $Glide
@onready var _air: SoundLoop = $Air


func _ready() -> void:
	rig.stepped.connect(_on_stepped)
	_has_feet = GameOptions.rig_enabled()
	hook.thrown.connect(say.bind(&"throw"))
	hook.bit.connect(_on_hook_bit)
	hook.missed.connect(_on_hook_missed)
	hook.released.connect(say.bind(&"reel"))
	_player.jumped.connect(_on_jumped)
	_player.landed.connect(_on_landed)
	_player.player_death.connect(_on_death)


func _physics_process(delta: float) -> void:
	if LevelSound.of(self) == null:
		return
	if _was_dead and not _player.is_dead:
		say(&"respawn")
	_was_dead = _player.is_dead
	_feel_floor()
	if not _has_feet and _player.is_on_floor():
		_walk(absf(_player.velocity.x) * delta)
	var speed := _player.velocity.length()
	var swings := _player.is_hooked() or _player.is_attached_to_rope
	_air.amount = clampf((speed - (SWING_FROM if swings else AIR_FROM)) / AIR_SPAN, 0.0, 1.0)
	_air.turn(_air.amount > 0.0 and not _player.is_on_floor())
	_slide.amount = clampf(_player.velocity.y / SLIDE_FULL, 0.0, 1.0)
	_slide.turn(_player.is_on_wall_only() and _player.velocity.y > SLIDE_FROM)
	_groan_left -= delta
	if _player.is_attached_to_rope and not _hangs:
		_groan(1.0)
	_hangs = _player.is_attached_to_rope
	if swings:
		_swing(signf(_player.velocity.x))


# does not ask if the level listens, his death is heard too
func say(key: StringName, force := 1.0, echo := 0.0) -> void:
	_sound(key, global_position, force, echo, _on_ground)


func start_glide() -> void:
	say(&"cloak")
	_glide.turn(true)


func stop_glide() -> void:
	_glide.turn(false)


func land_slam() -> void:
	say(&"slam", 1.0, 1.0)
	say(&"land_hard", 0.7)


func _sound(key: StringName, at: Vector2, force: float, echo: float, on_ground: bool) -> void:
	var sound := LevelSound.of(self)
	if sound != null:
		sound.play(key, at, force, REACH, on_ground)
		sound.echo(at, force * echo, REACH)


# what he touched last, a snapped floor reports nothing
func _feel_floor() -> void:
	for i in _player.get_slide_collision_count():
		_on_ground = _is_ground(_player.get_slide_collision(i).get_collider() as Node)
	_slide.on_ground = _on_ground


func _is_ground(body: Node) -> bool:
	return body != null and (body.is_in_group(GROUND) or body is TileMapLayer and not body.is_in_group(TIMBER))


func _swing(side: float) -> void:
	if side != 0.0 and side != _swing_side and _groan_left <= 0.0:
		_groan(0.6)
	_swing_side = side


# his own line is a rope, what hangs in the level is a chain
func _groan(force: float) -> void:
	_groan_left = GROAN_PAUSE
	_sound(&"chain" if _player.is_attached_to_rope else &"rope", global_position, force, 0.0, false)


func _walk(by: float) -> void:
	_walked += by
	if _walked > STRIDE:
		_walked -= STRIDE
		_on_stepped()


func _on_stepped() -> void:
	say(&"step", clampf(absf(_player.velocity.x) / RUN, 0.25, 1.0))


func _on_death() -> void:
	say(&"death")
	var sound := LevelSound.of(self)
	var level := null if sound == null else LevelManager.of(sound)
	if level != null and global_position.y > level.respawn_height:
		say(&"drown")


func _on_jumped() -> void:
	say(&"step", 1.0)


func _on_landed(speed: float) -> void:
	if speed < HARD_FALL:
		say(&"land", remap(speed, SOFT_FALL, HARD_FALL, 0.5, 1.0))
	else:
		say(&"land_hard", minf(remap(speed, HARD_FALL, SLAM_FALL, 0.6, 1.0), 1.0), 0.5)


func _on_hook_bit(at: Vector2, target: Node2D) -> void:
	_sound(&"bite", at, 1.0, 0.4, _is_ground(target))
	_groan(0.8)


func _on_hook_missed(at: Vector2, normal: Vector2) -> void:
	if normal == Vector2.ZERO:
		_sound(&"miss", at, 1.0, 0.0, false)
	else:
		_sound(&"bounce", at, 1.0, 0.3, true)


func _on_hazard_met(area: Area2D) -> void:
	if area.is_in_group(IMPALES):
		say(&"impaled")
	elif area.is_in_group(DROWNS):
		say(&"drown")
