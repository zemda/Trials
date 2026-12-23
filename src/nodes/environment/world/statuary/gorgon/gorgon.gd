class_name Gorgon
extends Node2D
## She at the end of the journey. Nothing hurts her but her own look: thrown back from her spots it turns her snakes to stone,
## and with no snake left herself. Her place is the foot of the wall her head fills, his hall lies to the left.

signal hit(spot: GorgonSpot)
signal beaten
## the way is open
signal fallen

## px around her hall in which she moves at all
const SEEN := 420.0

@export var eyes: Mask
@export var face: GorgonFace
@export var body: FallsToDust
@export var ray: GorgonRay
## where a snake hangs while he stands on the last spot, no spot has snakes but that one hits her
@export var veil: Marker2D
## of the hall that lies in the dark behind it
@export var veiled := Rect2(-240.0, -520.0, 240.0, 120.0)
## her eyes open and her snakes bite while he is in here
@export var awake := Rect2(-776.0, -660.0, 836.0, 680.0)
## s until they open for the first time after he has come in
@export_range(0.5, 10.0, 0.1) var wakes_for := 3.2
@export_group("Biting")
## s after her eyes shut until the first shadow, and from one shadow to the next
@export_range(0.0, 2.0, 0.05) var first_after := 0.1
## the same when he has just come in or lives again
@export_range(0.0, 5.0, 0.05) var first_bite := 1.2
@export_range(0.1, 4.0, 0.05) var next_after := 1.3
## the first after he has come in, died or hit her gives him so much more time
@export_range(1.0, 4.0, 0.1) var first_slower := 2.0
## once some snakes are stone one of the others no longer hangs still, s after her eyes opened its shadow falls
@export_range(0.0, 1.5, 0.05) var bold_after := 0.4
@export_group("The end")
## light of the first morning, it comes as she falls
@export var dawn: CanvasItem
@export_range(0.5, 10.0, 0.1) var dawns_for := 4.0
## s her eyes stay shut once no snake lives
@export_range(0.5, 4.0, 0.1) var shut_at_last := 1.2
@export_range(0.5, 6.0, 0.1) var stone_for := 2.4

@export_storage var is_beaten := false

var _player: Player
var _snakes: Array[GorgonSnake] = []
var _spots: Array[GorgonSpot] = []
var _shut_for := 0.0
var _to_bite := 0.0
var _last: GorgonSnake
## bites while she looks
var _bold: GorgonSnake
var _has_bitten := false
var _is_awake := false
var _is_over := false
var _is_near := true
var _ends_in := 0.0

@onready var _sound: SoundCue = $Sound


func _enter_tree() -> void:
	add_to_group(LevelManager.RESETS)
	add_to_group(LevelManager.STANDS_STILL)
	# her eyes have moved, he has not
	process_physics_priority = -20


func _ready() -> void:
	_player = GameManager.get_player()
	_snakes = snakes()
	_spots.assign(find_children("*", "GorgonSpot"))
	_shut_for = eyes.shut_for
	eyes.stirred.connect(_on_stirred)
	eyes.opened.connect(_on_opened)
	eyes.closed.connect(_on_closed)
	eyes.look.turned_back.connect(_on_turned_back)
	body.gone.connect(fallen.emit)
	body.began.connect(_dawn)
	for snake in _snakes:
		snake.bitten.connect(_on_bitten)
	reset()


func _physics_process(delta: float) -> void:
	if _is_over and not _player.is_dead:
		reset()
	var him := to_local(_player.global_position)
	if awake.grow(SEEN).has_point(him) != _is_near:
		_come_near(not _is_near)
	if not _is_near:
		return
	if is_beaten:
		_end(delta)
	elif not _is_over:
		if awake.has_point(him) != _is_awake and not _player.is_dead:
			_wake(not _is_awake)
		if _is_awake:
			_bite(delta)
	face.move(delta, _player.global_position)
	for i in _snakes.size():
		_snakes[i].crown = face.crown(i)
		if not _snakes[i].is_stone:
			_snakes[i].move(delta)


func _process(delta: float) -> void:
	if is_beaten:
		return
	var opens := 1.0 - clampf(eyes.left / eyes.stirs_for, 0.0, 1.0)
	if eyes.look.is_open:
		# it sinks before it goes out
		face.lids = 1.0 if eyes.open_for == 0.0 else 1.0 - 0.7 * opens
		eyes.look.modulate.a = face.lids
	else:
		face.lids = move_toward(face.lids, 0.0, delta * 8.0)
	for spot in _spots:
		spot.gleam(opens if _is_open_to(spot) and not eyes.look.is_open else 0.0)


func reset() -> void:
	# whoever bit him is seen on him until he lives again
	_is_over = _player.is_dead and _is_awake and not is_beaten
	if _is_over:
		eyes.process_mode = Node.PROCESS_MODE_DISABLED
		return
	_last = null
	_bold = null
	_come_near(true)
	_ends_in = 0.0
	(eyes.look as GorgonLook).veil = Rect2()
	_wake(false)
	ray.stop()
	if is_beaten:
		eyes.show_lids(false, 0.0)
		body.is_dust = true
		body.reset()
	face.go_back(is_beaten)
	dawn.modulate.a = 1.0 if is_beaten else 0.0
	for i in _snakes.size():
		_snakes[i].crown = face.crown(i)
		_snakes[i].go_back()
	for spot in _spots:
		spot.gleam(0.0)
		spot.show_flag()
	_after_hit()


## nobody sees her, nothing of her runs
func _come_near(on: bool) -> void:
	_is_near = on
	set_process(on)
	face.set_process(on)
	for snake in _snakes:
		snake.set_process(on)


func snakes() -> Array[GorgonSnake]:
	var found: Array[GorgonSnake] = []
	found.assign(find_children("*", "GorgonSnake"))
	return found


func _wake(on: bool) -> void:
	_is_awake = on
	_has_bitten = false
	_to_bite = first_bite
	eyes.reset()
	eyes.left = wakes_for
	eyes.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	if not on:
		_on_closed()


func _bite(delta: float) -> void:
	_to_bite -= delta
	if _to_bite > 0.0 or _player.is_dead:
		return
	var snake := _bold if eyes.look.is_open else _nearest()
	if snake == null or not snake.is_feeling():
		return
	var takes := snake.aims_for * (1.0 if _has_bitten else first_slower)
	if eyes.left - (0.0 if eyes.look.is_open else eyes.stirs_for) < takes + snake.falls_for:
		return
	_to_bite = next_after
	_last = snake
	snake.bite(_player.body_rect().get_center() + Vector2(0.0, _player.body_rect().size.y * 0.5), takes)


## not the same twice while there is another
func _nearest() -> GorgonSnake:
	var best: GorgonSnake = null
	var least := INF
	for snake in _snakes:
		if snake.is_stone or not snake.is_feeling():
			continue
		var away := absf(snake.global_position.x - _player.global_position.x) + (2000.0 if snake == _last else 0.0)
		if away < least:
			least = away
			best = snake
	return best


func _is_open_to(spot: GorgonSpot) -> bool:
	return not spot.is_used and (not spot.snakes.is_empty() or _living() == 0)


func _living() -> int:
	return _snakes.reduce(func(count: int, snake: GorgonSnake) -> int: return count + (0 if snake.is_stone else 1), 0)


func _after_hit() -> void:
	eyes.shut_for = shut_at_last if _living() == 0 else _shut_for
	var falls: Array[Rect2] = []
	for spot in _spots:
		if _is_open_to(spot):
			falls.append(spot.box())
	(eyes.look as GorgonLook).fall_on(falls)


func _on_stirred() -> void:
	face.hiss()
	var look := eyes.look as GorgonLook
	var here := Rect2(global_position + veiled.position, veiled.size)
	var veiler: GorgonSnake = null
	if here.has_point(_player.global_position):
		for snake in _snakes:
			if not snake.is_stone:
				veiler = snake
	look.veil = here if veiler != null else Rect2()
	_bold = _nearest() if veiler == null and _living() < _snakes.size() else null
	for snake in _snakes:
		if snake == veiler:
			snake.veil(veil.global_position)
		elif snake != _bold:
			snake.rise()


func _on_opened() -> void:
	face.stare()
	_to_bite = bold_after


func _on_closed() -> void:
	if is_beaten or _is_over:
		return
	face.rest()
	(eyes.look as GorgonLook).veil = Rect2()
	_to_bite = first_after
	for snake in _snakes:
		snake.feel()


func _on_bitten() -> void:
	_has_bitten = true
	_player.camera.shake(3.0, 0.2)


func _on_turned_back() -> void:
	var from := _player.body_rect().get_center()
	for spot in _spots:
		if spot.holds(_player.body_rect()) and _is_open_to(spot):
			_hurt(spot, from)
			return
	# it goes over him into the wall
	ray.fly(from, [from + (from - eyes.look.global_position).normalized() * 400.0])


func _hurt(spot: GorgonSpot, from: Vector2) -> void:
	var ends := PackedVector2Array()
	for snake in spot.snakes:
		ends.append(snake.to_global(snake.stone_head()))
		snake.turn_to_stone()
	face.recoil()
	_sound.say_at(from, &"crack")
	for snake in _snakes:
		snake.shake(Vector2(500.0, 0.0))
	_player.camera.shake(6.0, 0.4)
	if spot.snakes.is_empty():
		ends.append(eyes.look.global_position)
		is_beaten = true
		_ends_in = stone_for
		face.is_stone = true
		eyes.process_mode = Node.PROCESS_MODE_DISABLED
		beaten.emit()
	ray.fly(from, ends)
	_has_bitten = false
	spot.use(_player)
	_after_hit()
	hit.emit(spot)


func _dawn() -> void:
	create_tween().tween_property(dawn, ^"modulate:a", 1.0, dawns_for)


func _end(delta: float) -> void:
	if _ends_in <= 0.0:
		return
	_ends_in -= delta
	if _ends_in <= 0.0:
		body.let_go()
