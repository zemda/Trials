extends FSMState
## onto the near end of the thread, then along it towards him

## px between them that counts as reaching him
const CAUGHT := 14.0

var _on := false
var _near := Vector2.ZERO
var _far := Vector2.ZERO
var _beat := 0.0

var weaver: FollowingWeaver:
	get:
		return host as FollowingWeaver


func _enter() -> void:
	var line := weaver.line
	var left_near := line.left.distance_to(weaver.global_position) < line.right.distance_to(weaver.global_position)
	_near = line.left if left_near else line.right
	_far = line.right if left_near else line.left
	_on = false


func update(delta: float) -> void:
	var line := weaver.line
	if line == null or line.way != ThreadLine.Way.TIED:
		transition_to.emit(states.FALL if _on else states.HOME)
		return
	_beat -= delta
	if _beat <= 0.0:
		_beat = 0.3
		weaver.tick()
	var at := weaver.global_position
	if not _on:
		_on = weaver.walk(weaver.position + _near - at, weaver.speed, delta)
		return
	var x := move_toward(at.x, _far.x, weaver.speed * delta)
	weaver.figure.face(x - at.x)
	weaver.position += Vector2(x, line.height_at(x)) - at
	var feet := weaver.player.body_rect()
	if x == _far.x or weaver.global_position.distance_to(Vector2(feet.get_center().x, feet.end.y)) < CAUGHT:
		transition_to.emit(states.HOME)
