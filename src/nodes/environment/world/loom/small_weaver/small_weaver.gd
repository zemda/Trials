class_name SmallWeaver
extends Node2D
## One of the small ones: harmless, minds its work, ducks, and leaves it when the threads hum.

## it leaves when this one starts
@export var hum: ThreadHum
## in tiles round it, outside nothing runs
@export var wakes := Vector2i(40, 24)
## px, it ducks when he comes this near
@export var shy := 36.0
## where it goes when it leaves, px from its place
@export var way_out := Vector2(96, 0)
@export var scurry := 70.0
## seconds it stands frozen before it goes
@export var hush := 0.9

var home := Vector2.ZERO
var player: Player
var _ducked := 0.0

@onready var fsm: FSM = $FSM
@onready var figure: WeaverFigure = $Rig
@onready var _work: AudioStreamPlayer2D = $Work


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	home = position
	fsm.host = self
	var box := RectangleShape2D.new()
	box.size = Vector2(wakes) * 16.0
	($Wake/Shape as CollisionShape2D).shape = box
	($Wake as Area2D).body_entered.connect(_wake)
	($Wake as Area2D).body_exited.connect(_sleep)
	if hum != null:
		hum.began.connect(_leave)
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	_ducked -= delta
	fsm.step(delta)
	figure.step(delta, _ducked > 0.0 or player.global_position.distance_to(global_position) < shy)


func reset() -> void:
	position = home
	show()
	_ducked = 0.0
	figure.settle()
	fsm.change_state_to_default()
	reset_physics_interpolation()


## for a shuttle or anything else that passes over it
func duck(seconds: float) -> void:
	_ducked = seconds


## one beat of its work, seen and heard
func tick() -> void:
	figure.nod()
	_work.play()


func face(x: float) -> void:
	figure.face(x - global_position.x)


## true once it is there
func walk(to: Vector2, speed: float, delta: float) -> bool:
	figure.face(to.x - position.x)
	position = position.move_toward(to, speed * delta)
	return position == to


func _leave() -> void:
	if fsm.current_state.state_name not in [&"FLEE", &"GONE"]:
		fsm.change_state_to(fsm.states["FLEE"])


func _wake(body: Node2D) -> void:
	player = body as Player
	set_physics_process(true)


func _sleep(_body: Node2D) -> void:
	if _may_sleep():
		set_physics_process(false)


## false while it is half way through something that has to end
func _may_sleep() -> bool:
	return fsm.current_state.state_name != &"FLEE"
