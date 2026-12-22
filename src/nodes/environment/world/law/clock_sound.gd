class_name ClockSound
extends AudioStreamPlayer2D
## sounds only while the world's time runs, and its place in the stream is that time: it breaks off within the note, goes on from there, and has gone back when the world has

## it is cut down in the tick time stops, and gone when the stop is longer than a blip
const HUSH := 16.0

## seconds it has been going on when the level starts
@export var before := 0.0
## off for what happens only once
@export var loops := true

## how loud it is while time runs, in dB
var loudness: float:
	set(value):
		loudness = value
		_mix()

var _law: WorldLaw
var _time: AirTime


func _ready() -> void:
	loudness = volume_db
	_law = WorldLaw.of(self)
	_time = AirTime.of(self)
	_law.passed.connect(_on_passed)
	_law.felt.connect(_on_felt)
	_law.flow_changed.connect(_mix.unbind(1))


func _mix() -> void:
	volume_db = loudness if _law == null or _law.flow > 0 else loudness - HUSH


func _on_felt(flow: int) -> void:
	if flow <= 0:
		stop()


func _on_passed(ticks: int) -> void:
	if ticks < 0 or playing or global_position.distance_to(GameManager.get_player().global_position) > max_distance:
		return
	var at := _time.now() + before
	if loops or at < stream.get_length():
		play(fposmod(at, stream.get_length()))
