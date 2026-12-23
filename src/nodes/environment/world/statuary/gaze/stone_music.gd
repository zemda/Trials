extends MusicLead
## the stone of the music walks while stone walks behind him


func _physics_process(_delta: float) -> void:
	second = Engine.get_physics_frames() - StoneGrind.near_at <= 1
