class_name HouseGroan
extends AudioStreamPlayer2D
## the timbers of a thrown house as long as it is tipping over

var _clock: JumpClock
var _tips := false


func _ready() -> void:
	_clock = RoomClock.around(self) as JumpClock
	_clock.moved.connect(_on_moved)
	WorldLaw.of(self).felt.connect(_on_felt)


func _on_moved(ticks: int) -> void:
	var tips := not is_equal_approx(fposmod(_clock.steps_at(ticks), 1.0), 0.0)
	if tips and not _tips:
		play()
	_tips = tips


func _on_felt(flow: int) -> void:
	if flow <= 0:
		stop()
