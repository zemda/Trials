class_name CastShadows
extends Node2D
## The footlights throw everyone on the stage large onto the sheet this lives on. A lamp left and a lamp right of him, so a second shadow takes over as he walks on.

const SOFT := preload("res://assets/shaders/stage/thrown_shadow.gdshader")
## share of the light under which a shadow is not worth drawing
const FAINT := 0.08

## how much bigger than him, on the sheet
@export var enlarges := 3.1
## px between two lamps and where one of them stands
@export var spacing := 160.0
@export var first := 528.0
@export var tone := Color(0.03, 0.02, 0.02, 0.86)
## px/s the light goes up or down with the floor
@export var climbs := 420.0

var _thrown: Array[RigSnapshot] = []
var _floors := PackedFloat32Array()
var _scale := 0.6


func _ready() -> void:
	_scale = (get_parent() as VistaPlane).near_scale
	material = ShaderMaterial.new()
	(material as ShaderMaterial).shader = SOFT


func _process(delta: float) -> void:
	while _thrown.size() < ShadowThrower.on_stage.size() * 2:
		_thrown.append(_new_shadow())
	for i in ShadowThrower.on_stage.size():
		var who := ShadowThrower.on_stage[i]
		var pose := who.pose()
		if pose == null:
			_floors[i] = NAN
			for side in 2:
				_thrown[2 * i + side].visible = false
			continue
		var ground := who.floor_height()
		_floors[i] = ground if is_nan(_floors[i]) else move_toward(_floors[i], ground, climbs * delta)
		var left := floorf((who.global_position.x - first) / spacing) * spacing + first
		var way := (who.global_position.x - left) / spacing
		_throw(_thrown[2 * i], pose, Vector2(left, _floors[i]), 1.0 - way)
		_throw(_thrown[2 * i + 1], pose, Vector2(left + spacing, _floors[i]), way)


func _throw(shadow: RigSnapshot, pose: RigPose, lamp: Vector2, share: float) -> void:
	shadow.visible = share > FAINT
	if not shadow.visible:
		return
	shadow.global_transform = Transform2D(0.0, Vector2.ONE * enlarges * _scale, 0.0, lamp * (1.0 - enlarges) * _scale)
	shadow.set_pose(pose)
	shadow.self_modulate = Color(tone, tone.a * smoothstep(FAINT, 0.7, share))


func _new_shadow() -> RigSnapshot:
	var shadow := RigSnapshot.new()
	shadow.material = material
	shadow.fit_margin = 10.0
	shadow.clear_margin = 10.0
	shadow.visibility_layer = 1
	add_child(shadow)
	if _thrown.size() % 2 == 0:
		_floors.append(NAN)
	return shadow
