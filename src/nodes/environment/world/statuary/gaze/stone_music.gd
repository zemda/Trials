extends MusicLead


func _physics_process(_delta: float) -> void:
	second = Engine.get_physics_frames() - StoneGrind.near_at <= 1
