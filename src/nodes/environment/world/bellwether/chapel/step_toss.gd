extends Node
## her step goes through him who stands

@export var speed := 112.0


func _ready() -> void:
	add_to_group(Chapel.LOOSE)


func footfall() -> void:
	var rig := GameManager.get_player().get_node_or_null("Rig") as PlayerRig
	if rig != null:
		rig.toss(speed)
