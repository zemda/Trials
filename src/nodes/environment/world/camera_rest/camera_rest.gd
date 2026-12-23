class_name CameraRest
extends Area2D
## while the player is in here the camera stays on its middle

const TILE := 16.0
## tiles past its border before it lets go of him
const LETS_GO := 1.0
## seconds in which it takes him over and hands him back, longer over a long way
const HANDS_OVER := 0.5
## seconds before he runs out of it in which the view already goes back to him, and px he sees ahead by then
const LEAVES := 0.4
const SEES := 160.0
## px he may be above or below the middle of the view
const IN_SIGHT := 200.0

## in tiles
@export var size := Vector2i(46, 26)
## from the middle to where the camera rests, in tiles
@export var look := Vector2.ZERO
## tiles from the left and right border over which it goes there with him, 0 pans on every side once he is not in a jump
@export var glide := 0.0

## the ones he is in, the last has the camera
static var _around: Array[CameraRest] = []

var _holds := false
## how far it has taken him over, 0 to 1
var _held := 0.0
var _was := Vector2.ZERO
var _aloft := 0.0
var _is_led := false
var _has_left := false

@onready var _looks := look
@onready var _shape: CollisionShape2D = $Shape


func _init() -> void:
	add_to_group(LevelManager.RESETS)


func _ready() -> void:
	var box := RectangleShape2D.new()
	box.size = Vector2(size) * TILE
	_shape.shape = box
	set_physics_process(false)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _exit_tree() -> void:
	_around.erase(self)


func reset() -> void:
	look = _looks


## another place to rest on, in tiles from the middle
func turn_to(place: Vector2) -> void:
	if look == place:
		return
	look = place
	if _has_him():
		_take(GameManager.get_player())


func _physics_process(delta: float) -> void:
	var player := GameManager.get_player()
	if glide <= 0.0:
		_wait(player, delta)
		return
	var him := player.global_position
	var inside := Vector2(size) * TILE / 2.0 - (player.body_rect().get_center() - global_position).abs()
	var deep := minf(inside.x, inside.y)
	_holds = deep > 0.0 or _holds and deep > -LETS_GO * TILE
	var way := _place() - him
	way.y = clampf(way.y, -IN_SIGHT, IN_SIGHT)
	var came_back := him.distance_to(_was) > PlayerCamera.MAX_STEP
	# a smoothstep is one and a half times as fast in its middle
	var seconds := maxf(HANDS_OVER, absf(way.y) * 1.5 / CameraGlide.SPEED)
	_held = move_toward(_held, float(_holds), 1.0 if came_back else delta / seconds)
	_was = him
	var pull := smoothstep(0.0, glide * TILE, inside.x) * smoothstep(0.0, 1.0, _held)
	if not _holds and pull == 0.0:
		_let_go(player)
		return
	if _is_led:
		player.camera.rest_on(him + way * pull)
	else:
		player.camera.pan_to(him + way * pull)
	_is_led = true


func _wait(player: Player, delta: float) -> void:
	_aloft = 0.0 if player.is_on_floor() else _aloft + delta
	if player.is_dead or not player.camera.may_go(_aloft):
		return
	if not _has_him():
		set_physics_process(false)
		if _around.is_empty():
			player.camera.pan_back()
		return
	if player.camera.has_cut():
		_has_left = false
	var stays := _stays(player)
	if stays and not _is_led:
		player.camera.pan_to(_place())
	elif not stays and not _has_left:
		player.camera.pan_back()
	_is_led = stays
	_has_left = not stays


# once let go he has to turn round for it
func _stays(player: Player) -> bool:
	var side := signf(player.velocity.x)
	var out := (player.global_position.x - global_position.x) * side
	if _has_left:
		return out < 0.0
	var sees := player.camera.half_view().x - (player.global_position.x - _place().x) * side
	return side == 0.0 or sees > SEES or _around.size() > 1 or size.x * TILE * 0.5 - out > absf(player.velocity.x) * LEAVES


func _on_body_entered(body: Node2D) -> void:
	_around.erase(self)
	if not _around.is_empty():
		_around.back().set_physics_process(false)
	_around.append(self)
	_take(body as Player)


func _on_body_exited(body: Node2D) -> void:
	if glide <= 0.0 or not _has_him():
		_let_go(body as Player)


func _has_him() -> bool:
	return not _around.is_empty() and _around.back() == self


func _take(player: Player) -> void:
	_is_led = false
	_has_left = false
	_aloft = 0.0
	_holds = true
	_was = player.global_position
	set_physics_process(true)


func _let_go(player: Player) -> void:
	_holds = false
	_held = 0.0
	set_physics_process(false)
	var had_him := _has_him()
	_around.erase(self)
	if not had_him:
		return
	if _around.is_empty():
		if glide > 0.0:
			player.camera.pan_back()
		else:
			_aloft = 0.0
			set_physics_process(true)
	else:
		_around.back()._take(player)


func _place() -> Vector2:
	return global_position + look * TILE
