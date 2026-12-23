class_name StageHeart
extends Heartbeat


func _ready() -> void:
	super()
	for stage: TakeStage in LevelManager.of(self).find_children("*", "TakeStage", true, false):
		stage.knocked.connect(func(_count: int) -> void: _beat())
