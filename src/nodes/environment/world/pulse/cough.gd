class_name Cough
extends Heartbeat
## one beat of his and what hangs under it stays open, and he is thrown off the floor into its wind

## it coughs a little by itself while he stands there and does not beat
signal tickled

const TREMOR := 2.5
const TREMOR_TIME := 0.35

## px around it in which his key is heard
@export var size := Vector2(320.0, 160.0)
## px per s it throws him up
@export var kick := 240.0
## s until it can cough again, for him who fell back out of the wind
@export var rest := 4.0
## s he stands there until it is tickled, 0 never
@export var patience := 0.0

var _quiet := 0.0


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)


func _physics_process(delta: float) -> void:
	super(delta)
	_quiet = _quiet + delta if _is_near() else 0.0
	if patience > 0.0 and _quiet >= patience:
		_quiet = 0.0
		_player.camera.shake(TREMOR, TREMOR_TIME)
		tickled.emit()


func reset() -> void:
	super()
	_quiet = 0.0


func is_tense(from := TENSE, _to := SLACK) -> bool:
	return age >= from and age < INF


# it stays open, nothing tells him to hurry
func is_trembling(_to := SLACK) -> bool:
	return false


func _answer() -> void:
	if age < rest or not _is_near():
		return
	_quiet = 0.0
	_beat()
	_player.launch(Vector2(_player.velocity.x, -kick))


func _is_near() -> bool:
	return Rect2(global_position - size / 2.0, size).has_point(_player.global_position)
