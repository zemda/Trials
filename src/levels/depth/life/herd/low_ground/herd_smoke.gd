class_name HerdSmoke
extends Node2D
# over the chimneys of the row it is a child of, up to where the air lies still

const WIDE := 170.0
const RISES := 64.0
const PIXEL := preload("res://levels/depth/life/herd/fog_noise.tres")

## px over the water
@export var still_air := 600.0
## of the chimneys that have a fire under them
@export var burning := 0.55

@onready var _row: HerdRow = get_parent()


func _ready() -> void:
	show_behind_parent = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	set_instance_shader_parameter(HouseFigure.DEPTH, _row.row - HouseRows.eye())


func _physics_process(_delta: float) -> void:
	if Engine.get_physics_frames() % _row.ticks_per_picture == 0:
		queue_redraw()


func _draw() -> void:
	for i in _row.houses.size():
		var house := _row.houses[i]
		if not house.is_seen or house.awake_for <= 0.0:
			continue
		var chimneys := house.painter.build.chimneys
		for j in chimneys.size():
			var luck := fposmod(sin(i * 12.99 + j * 78.23 + _row.dice * 3.7) * 43758.5, 1.0)
			if luck > burning:
				continue
			var from := house.painter.place_of(house.pose, chimneys[j])
			var tall := (from.y - _row.water + still_air) * lerpf(1.0, 0.42, luck / burning)
			var risen := minf(house.awake_for * RISES / tall, 1.2)
			draw_texture_rect(PIXEL, Rect2(from.x - WIDE * 0.5, from.y - tall, WIDE, tall), false, Color(risen, fposmod(i * 0.37 + j * 0.53 + _row.dice * 0.11, 1.0), house.pose.flare, 1.0))
