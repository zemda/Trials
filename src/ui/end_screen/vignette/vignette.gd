class_name Vignette
extends CanvasLayer
## the world the run ended in, the reward stands beside him

const REWARD := preload("res://ui/end_screen/vignette/RewardPicture.tscn")

var _level: LevelInfo

@onready var world: WorldWindow = $World
@onready var chest: RewardChest = $RewardChest


func _ready() -> void:
	world.placed.connect(_on_placed)


func show_level(level: LevelInfo) -> void:
	_level = level
	chest.position = world.anchor_of(level) + level.view.beside * WorldWindow.LEVEL_ZOOM - chest.size * Vector2(0.5, 1.0)
	world.visit(level)


func _on_placed(shown: Diorama) -> void:
	if shown.level != _level:
		return
	var reward: RewardPicture = REWARD.instantiate()
	reward.position = _level.view.spot + _level.view.beside
	shown.add_child(reward)
	chest.picture = reward
