class_name PuppetSounds
extends SoundCue

@export var figure: PuppetFigure


func _ready() -> void:
	figure.stepped.connect(tread.bind("step"))


func tread(how: String) -> void:
	tell("%s_%s" % [figure.wood, how])


func tell(key: StringName) -> void:
	say_at(figure.cross - figure.hangs_from, key)
