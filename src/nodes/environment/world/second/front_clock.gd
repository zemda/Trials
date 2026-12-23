class_name FrontClock
extends RoomClock
## the X key gives none of this time back

const FRONTS := &"front_clocks"


func _enter_tree() -> void:
	add_to_group(FRONTS)


func _on_passed(by: int) -> void:
	super(maxi(by, 0))
