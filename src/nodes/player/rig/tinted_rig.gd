class_name TintedRig
extends RigGroup

@export var tint := Color.WHITE:
	set(value):
		tint = value
		self_modulate = value

@onready var rig: PlayerRig = $Rig


func _ready() -> void:
	rig.attach_view_to(self)
