class_name LooseRow
extends Node2D
## The row somebody has woven under his cloth. Once he has stood before it, or goes on past it, it comes undone tone by tone and the small ones look after him.

@export var cloth: HungCloth
@export var end: LooseEnd
## where he stands before it, he goes on to the left
@export var before: Area2D
## seconds
@export var stands := 0.8
@export var weavers: Array[TrimmingWeaver] = []
## pitches, one for each piece of the row
@export var tones := PackedFloat64Array([1.26, 1.12, 1.0, 0.84, 0.75, 0.67])
## seconds from tone to tone
@export var beat := 0.22

const STILL := 20.0

var _time := 0.0
var _tone := 0
var _stood := 0.0
var _runs_out := false
@export_storage var _kept := false

@onready var _player: Player = GameManager.get_player()


func _ready() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.KEEPS)
	add_to_group(LevelManager.STANDS_STILL)
	before.body_entered.connect(func(_body: Node2D) -> void: _come())
	before.body_exited.connect(func(_body: Node2D) -> void: _go())
	set_physics_process(false)


func reset() -> void:
	set_physics_process(false)
	_runs_out = false
	cloth.pull_out(1.0 if _kept else 0.0, Vector2.INF)
	if _kept:
		end.slip()


func keep() -> void:
	_kept = cloth.undone > 0.0


func _come() -> void:
	if _runs_out or cloth.undone > 0.0:
		return
	_stood = 0.0
	set_physics_process(true)


func _go() -> void:
	if _runs_out or cloth.undone > 0.0:
		return
	set_physics_process(false)
	if _player.global_position.x < before.global_position.x:
		_begin()


func _begin() -> void:
	_runs_out = true
	end.slip()
	for weaver in weavers:
		weaver.look()
	_time = 0.0
	_tone = 0
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if not _runs_out:
		_stood = _stood + delta if absf(_player.velocity.x) < STILL else 0.0
		if _stood >= stands:
			_begin()
		return
	if _tone < tones.size() and _time >= _tone * beat:
		end.sound(tones[_tone])
		_tone += 1
	_time += delta
	var share := minf(_time / (tones.size() * beat), 1.0)
	cloth.pull_out(share, _player.global_position if share < 1.0 else Vector2.INF)
	if share == 1.0:
		_runs_out = false
		set_physics_process(false)
