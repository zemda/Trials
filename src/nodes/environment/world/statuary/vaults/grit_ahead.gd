class_name GritAhead
extends CPUParticles2D
## Grit that runs over the floor ahead of the first hound, so one outside the picture is seen coming too.

@export var wire: HoundWire
## px of floor to the right of this node
@export var length := 448.0
## px it is ahead of the hound
@export var ahead := 76.0
## px outside the picture from where one is still felt
@export var felt := 360.0

var _hounds: Array[StoneHound] = []
var _went: PackedFloat32Array

@onready var _from := global_position.x


func _ready() -> void:
	for piece in wire.get_children():
		if piece is StoneHound:
			_hounds.append(piece)
	_went.resize(_hounds.size())


func _physics_process(_delta: float) -> void:
	var picture := get_canvas_transform().affine_inverse() * get_viewport_rect()
	var at := NAN
	var to := 1.0
	for i in _hounds.size():
		var hound := _hounds[i]
		var goes := hound.along > _went[i] and hound.visible
		_went[i] = hound.along
		var here := hound.global_position.x
		if not goes or here < picture.position.x - felt or here > picture.end.x + felt:
			continue
		if is_nan(at) or (here - at) * hound.heading > 0.0:
			at = here
			to = hound.heading
	var where := clampf(at + ahead * to, picture.position.x + 6.0, picture.end.x - 6.0)
	emitting = not is_nan(at) and where > _from and where < _from + length
	if emitting:
		global_position.x = where
		direction.x = to
