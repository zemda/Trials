class_name HouseLamp
extends Node2D
# burns in both rows, also where the house itself is only an outline

const OUT := Color(0.3, 0.37, 0.52)

## stands where it is without one
@export var house: WalkingHouse

var burns := true:
	set(value):
		if value == burns:
			return
		burns = value
		_iron.modulate = Color.WHITE if burns else OUT
		_glow.visible = burns

@onready var _iron: Sprite2D = $Iron
@onready var _glow: Sprite2D = $Glow


func _enter_tree() -> void:
	if house != null:
		RenderingServer.frame_pre_draw.connect(_show)


func _exit_tree() -> void:
	if house != null:
		RenderingServer.frame_pre_draw.disconnect(_show)


func _show() -> void:
	visible = house.is_seen()
	if not visible:
		return
	HouseRows.show_at(self, house.on_picture(position))
	var before := HouseRows.eye() - house.at.y
	z_index = InRow.BEFORE_Z + 1 if before > HouseRows.HALF else (-1 if before > -HouseRows.HALF else InRow.BEHIND_Z)
