@abstract
class_name UnseenStone
extends Node2D
## Stone of a scene, a child of its stage. It wakes a while after the last lamp has left it, in the tick one falls on it it stands.

## it trembles, soon it moves
signal woke
## a lamp has caught it while it moved
signal caught

const LOOK := &"look"
const EYES := &"eyes"
## it trembles in the last part of that while
const TREMBLES := 0.35

## seconds
@export var wakes := 0.6
## what shows it, the ones without the stone material are only darkened
@export var stones: Array[CanvasItem] = []
## what trembles
@export var body: Node2D
@export var shade := Color(0.34, 0.46, 0.5)
@export var grind: StoneGrind
@export var dust: CPUParticles2D

var is_lit := false

var _eyes: ManyEyes
var _player: Player
var _dark := 0.0
var _shows_lit := false

@onready var stage: TakeStage = get_parent()


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	# it moves before he does, he may stand on it
	process_physics_priority = -20


func _ready() -> void:
	_eyes = PlayerGaze.of(self) as ManyEyes
	_player = GameManager.get_player()
	stage.began.connect(reset)
	# the stage itself is not ready yet
	(stage.get_node(^"Cast") as TakeCast).round_began.connect(go_back)
	_player.player_death.connect(_settle)


func _physics_process(delta: float) -> void:
	var lamp := _eyes.lamp_on(seen_at(), seen_from())
	var is_seen := lamp != ManyEyes.NOBODY
	if is_seen != _shows_lit:
		_look_like(is_seen, lamp)
	if is_asleep():
		dust.emitting = false
		return
	is_lit = is_seen
	var was_dark := _dark
	_dark = 0.0 if is_lit else _dark + delta
	var trembles_at := maxf(wakes - TREMBLES, 0.0)
	if was_dark <= trembles_at and _dark > trembles_at:
		woke.emit()
	elif was_dark > wakes and is_lit:
		caught.emit()
	var pace := 0.0
	if _dark > wakes:
		pace = stir(delta)
	else:
		stand(delta)
	_tremble()
	grind.follow(pace)
	dust.emitting = pace > 0.0


## it does not even wait for the dark
func is_asleep() -> bool:
	return not stage.take.has_begun()


## where a lamp holds it
@abstract func seen_at() -> Rect2


## which way the eyes have to look that hold it, 0 any
func seen_from() -> int:
	return 0


## unseen, returns the px per s it made
@abstract func stir(delta: float) -> float


func stand(_delta: float) -> void:
	pass


## the others are away, a new round begins
func go_back() -> void:
	pass


func reset() -> void:
	_dark = 0.0
	is_lit = false
	_look_like(false, Vector2.ZERO)
	_settle()
	grind.hush()
	reset_physics_interpolation()


## he is dead, it stands there as it killed him
func _settle() -> void:
	body.position.x = 0.0
	dust.emitting = false


func _tremble() -> void:
	var is_waking := _dark > wakes - TREMBLES and _dark <= wakes
	body.position.x = (1.0 if body.position.x <= 0.0 else -1.0) if is_waking else 0.0


func _look_like(lit: bool, lamp: Vector2) -> void:
	_shows_lit = lit
	for stone in stones:
		if stone.material != null:
			stone.set_instance_shader_parameter(LOOK, 1.0 if lit else 0.0)
			stone.set_instance_shader_parameter(EYES, lamp)
		else:
			stone.self_modulate = Color.WHITE if lit else shade
