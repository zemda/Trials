class_name StageHeart
extends Heartbeat
## The beast starts at every knock of the stage.


func _ready() -> void:
	super()
	for stage: TakeStage in LevelManager.of(self).find_children("*", "TakeStage", true, false):
		stage.knocked.connect(func(_count: int) -> void: _beat())
