class_name StoneHeart
extends SoundCue
## His heart while something is behind him: slow as long as it is far, quick when it could reach him, from the side it is on.

const GROUP := &"stone_heart"
const BEAT := &"heart"

## s between two beats
@export var slow := 1.05
@export var quick := 0.36
## how loud they are then, over the music
@export var softly := 1.1
@export var loudly := 2.0

var _near := 0.0
var _at := Vector2.ZERO
var _waited := 1.0


static func of(node: Node) -> StoneHeart:
	return node.get_tree().get_first_node_in_group(GROUP) as StoneHeart


func _enter_tree() -> void:
	add_to_group(GROUP)
	# after all who come
	process_physics_priority = -10


func feel(near: float, at: Vector2) -> void:
	if near > _near:
		_near = near
		_at = at


func _physics_process(delta: float) -> void:
	_waited = minf(_waited + delta / lerpf(slow, quick, _near), 1.0)
	if _near > 0.0 and _waited == 1.0:
		_waited = 0.0
		say_at(_at, BEAT, lerpf(softly, loudly, _near))
	_near = 0.0
