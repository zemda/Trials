class_name HeldBreath
extends MusicLead
## From the blow that splits the beam the strings are alone, while he falls there is nothing, and the music waits for the applause.

@export var beam: StringBeam
@export var call: CurtainCall
## the hall he falls into
@export var hall := Rect2()
## px over its boards where it ends, so his landing is heard
@export var boards := 48.0

var _has_landed := false


func _physics_process(_delta: float) -> void:
	var player := GameManager.get_player()
	var is_cut := beam.time > 0.0
	var is_in_hall := hall.has_point(player.global_position)
	_has_landed = is_cut and (_has_landed or is_in_hall and player.global_position.y > hall.end.y - boards)
	silent = not call.is_over and (is_cut or is_in_hall)
	var sound := LevelSound.of(self)
	if sound != null:
		sound.hushed = is_cut and not _has_landed and beam.time > beam.waits
