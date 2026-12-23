extends MusicLead

@onready var _heart: Heartbeat = get_parent()


func place() -> float:
	return _heart.place_in_bar()
