class_name RestlessStone
extends SeenStone
## One figure in several poses, far on a sheet or in the room. Behind his back it takes the next one, whoever looks again finds it stone.

const THERE := &"there"
## s behind his back until it stirs
const WAITS := 0.35
## s from one pose to the next
const STIRS := 0.45

var _pose := 0
var _unseen := 0.0


func _ready() -> void:
	super()
	for stone in stones:
		stone.visible = stone == stones[0]


func _process(delta: float) -> void:
	super(delta)
	var next := (_pose + 1) % stones.size()
	var stands := stones[_pose]
	if _gaze.sees(stands.global_position if _sheet == null else _sheet.in_front(stands.position)):
		if _unseen > WAITS:
			_stand(next)
		_unseen = 0.0
		return
	_unseen += delta
	var gone := clampf((_unseen - WAITS) / STIRS, 0.0, 1.0)
	stones[next].visible = gone > 0.0
	stones[next].set_instance_shader_parameter(THERE, gone)
	stones[_pose].set_instance_shader_parameter(THERE, 1.0 - gone)


func _stand(pose: int) -> void:
	stones[_pose].visible = false
	stones[pose].visible = true
	stones[pose].set_instance_shader_parameter(THERE, 1.0)
	_pose = pose
