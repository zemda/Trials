class_name CameraRest
extends Area2D
## while the player is in here the camera stays on its middle

const TILE := 16.0
## tiles past its border before it lets go of him
const LETS_GO := 1.0
## seconds in which it takes him over and hands him back
const HANDS_OVER := 0.5
## px he may be above or below the middle of the view
const IN_SIGHT := 200.0

## in tiles
@export var size := Vector2i(46, 26)
## from the middle to where the camera rests, in tiles
@export var look := Vector2.ZERO
## tiles from the left and right border over which it goes there with him, 0 pans at once on every side
@export var glide := 0.0

var _holds := false
## how far it has taken him over, 0 to 1
var _held := 0.0
var _was := Vector2.ZERO

@onready var _shape: CollisionShape2D = $Shape


func _ready() -> void:
	var box := RectangleShape2D.new()
	box.size = Vector2(size) * TILE
	_shape.shape = box
	set_physics_process(false)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _physics_process(delta: float) -> void:
	var player := GameManager.get_player()
	var him := player.global_position
	var inside := Vector2(size) * TILE / 2.0 - (player.body_rect().get_center() - global_position).abs()
	var deep := minf(inside.x, inside.y)
	_holds = deep > 0.0 or _holds and deep > -LETS_GO * TILE
	var came_back := him.distance_to(_was) > PlayerCamera.MAX_STEP
	_held = move_toward(_held, float(_holds), 1.0 if came_back else delta / HANDS_OVER)
	_was = him
	var pull := smoothstep(0.0, glide * TILE, inside.x) * smoothstep(0.0, 1.0, _held)
	if not _holds and pull == 0.0:
		_let_go(player)
		return
	var way := (_place() - him) * pull
	player.camera.rest_on(him + Vector2(way.x, clampf(way.y, -IN_SIGHT, IN_SIGHT)))


func _on_body_entered(body: Node2D) -> void:
	if glide <= 0.0:
		(body as Player).camera.rest_on(_place())
		return
	_holds = true
	_was = body.global_position
	set_physics_process(true)


func _on_body_exited(body: Node2D) -> void:
	if glide <= 0.0:
		_let_go(body as Player)


func _let_go(player: Player) -> void:
	_held = 0.0
	set_physics_process(false)
	player.camera.follow()


func _place() -> Vector2:
	return global_position + look * TILE
