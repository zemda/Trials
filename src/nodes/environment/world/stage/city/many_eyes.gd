class_name ManyEyes
extends PlayerGaze
## He and each of his old selves has a lamp for eyes. Whatever lies in one of them is seen, nothing else is.

const NOBODY := Vector2.INF

## px it shines far and high
@export var lamp := Vector2(480.0, 80.0)
## a lamp that shines right
@export var light: PackedScene

var _puppets: Array[TakePuppet] = []
# his first, then theirs
var _lights: Array[Node2D] = []


func _ready() -> void:
	super()
	_puppets.assign(LevelManager.of(self).find_children("*", "TakePuppet", true, false))
	for i in _puppets.size() + 1:
		var shown: Node2D = light.instantiate()
		shown.visible = false
		add_child(shown)
		_lights.append(shown)


func _physics_process(delta: float) -> void:
	if not _player.is_carried:
		super(delta)
	_show_lights.call_deferred()


func sees(point: Vector2) -> bool:
	return lamp_on(Rect2(point, Vector2.ZERO)) != NOBODY


## his first, then those of his old selves, the ones that are out are hidden
func lamps() -> Array[Node2D]:
	return _lights


## the eyes it is seen with. way is where they have to look, 0 any
func lamp_on(body: Rect2, way := 0) -> Vector2:
	if way != -side and _shines(eyes(), side, body):
		return eyes()
	for puppet in _puppets:
		if _is_awake(puppet) and way != -puppet.looks() and _shines(eyes_of(puppet), puppet.looks(), body):
			return eyes_of(puppet)
	return NOBODY


func eyes_of(puppet: TakePuppet) -> Vector2:
	return puppet.global_position + eyes() - _player.global_position


func _is_awake(puppet: TakePuppet) -> bool:
	return puppet.knows_a_take() and not puppet.is_held and puppet.can_process()


func _shines(from: Vector2, way: int, body: Rect2) -> bool:
	return Rect2(from.x if way > 0 else from.x - lamp.x, from.y - lamp.y * 0.5, lamp.x, lamp.y).intersects(body)


# once everybody has moved
func _show_lights() -> void:
	_show_light(_lights[0], eyes(), light_side, not _player.is_dead)
	for i in _puppets.size():
		var is_on := _is_awake(_puppets[i])
		_show_light(_lights[i + 1], eyes_of(_puppets[i]), _puppets[i].looks() if is_on else 1, is_on)


func _show_light(shown: Node2D, at: Vector2, way: float, is_on: bool) -> void:
	var is_new := (shown.scale.x > 0.0) != (way > 0.0) or not shown.visible
	shown.visible = is_on
	shown.global_position = at
	shown.scale.x = way
	if is_new and is_on:
		shown.reset_physics_interpolation()
