class_name PuppetSounds
extends SoundCue
## Wooden feet and strings. Each wood has a voice of its own, so one hears which of them walks where.

@export var figure: PuppetFigure


func _ready() -> void:
	figure.stepped.connect(tread.bind("step"))


func tread(how: String) -> void:
	tell("%s_%s" % [figure.wood, how])


func tell(key: StringName) -> void:
	say_at(figure.cross - figure.hangs_from, key)
