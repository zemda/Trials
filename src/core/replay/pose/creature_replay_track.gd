class_name CreatureReplayTrack
extends ReplayTrack

@export var view: NodePath

# it leaves its host when that dies
@onready var _view: CreatureView = get_node(view)


func make_pose() -> ReplayPose:
	return CreatureReplayPose.new(_view)


func read_rot() -> float:
	return _view.report().angle


func read_flip() -> bool:
	return _view.report().facing < 0.0
