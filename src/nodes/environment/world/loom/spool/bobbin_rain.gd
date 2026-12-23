class_name BobbinRain
extends Node2D
## Bobbins drop out of an opening by the clock while he is near.

## px from here to the right, the columns are spread over it
@export var width := 128.0
@export var columns := 4
## seconds between two in one column
@export var every := 0.5
## seconds a column is behind the one left of it
@export var stagger := 0.12
## the way they roll off what they land on when it is level
@export_range(-1.0, 1.0, 2.0) var drift := 1.0
## in tiles round the middle, outside nothing falls
@export var wakes := Vector2i(56, 36)
@export var bobbin: PackedScene
## as many as are ever on their way at once
@export var stock := 24

var _pool: Array[LoomSpool] = []
var _next := 0
var _clock := 0.0


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	for i in stock:
		var one: LoomSpool = bobbin.instantiate()
		add_child(one)
		one.put_away()
		_pool.append(one)
	var box := RectangleShape2D.new()
	box.size = Vector2(wakes) * 16.0
	($Wake/Shape as CollisionShape2D).shape = box
	($Wake as Area2D).position = Vector2(width * 0.5, wakes.y * 4.0)
	($Wake as Area2D).body_entered.connect(func(_body: Node2D) -> void: set_physics_process(true))
	($Wake as Area2D).body_exited.connect(func(_body: Node2D) -> void: _sleep())
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	var before := _clock
	_clock += delta
	for i in columns:
		var shift := i * stagger
		if _clock >= shift and floorf((_clock - shift) / every) > floorf((before - shift) / every):
			var at := global_position + Vector2(width * (i + 0.5) / columns, 0.0)
			# one for the row, the rest of it is heard where it lands
			if i == 0:
				($Cue as SoundCue).say_at(at, &"falls")
			_pool[_next].launch(at, Vector2.ZERO, drift)
			_next = (_next + 1) % _pool.size()


func reset() -> void:
	_clock = 0.0
	_next = 0
	for one in _pool:
		one.put_away()


func _sleep() -> void:
	reset()
	set_physics_process(false)
