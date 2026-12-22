class_name TurnedFigure
extends PuppetFigure
## It acts the way up of the take and is seen turned over.

var mirror := Transform2D.IDENTITY


func _process(delta: float) -> void:
	super(delta)
	if visible:
		global_transform = mirror * global_transform
