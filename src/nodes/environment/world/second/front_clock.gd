class_name FrontClock
extends RoomClock
## the time of what comes after the player, over as many rooms as it covers
## X gives none of it back, and what flies in those rooms never finds it

const FRONTS := &"front_clocks"


func _enter_tree() -> void:
	add_to_group(FRONTS)


func _on_passed(by: int) -> void:
	super(maxi(by, 0))
