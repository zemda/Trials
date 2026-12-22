extends MusicLead
## the music keeps the bar of the heart it stands under

@onready var _heart: Heartbeat = get_parent()


func place() -> float:
	return _heart.place_in_bar()
