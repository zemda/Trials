class_name WormShadow
extends Line2D
## The shadow of the worm on a sheet, seen only while a beat shines through the skin. Its points are texels of the sheet

const SHEET := &"sheet"
const TAKES: Array[StringName] = [&"tones", &"heat", &"strength"]
const FOLLOWS: Array[StringName] = [LitByBeat.AGE, LitByBeat.DEEP]

@onready var _sheet: BeastSheet = get_parent()
@onready var _skin := _sheet.material as ShaderMaterial
@onready var _shade := material as ShaderMaterial


func _ready() -> void:
	_shade.set_shader_parameter(SHEET, _sheet.texture)
	await _sheet.ready
	_take(TAKES)


func _process(_delta: float) -> void:
	_take(FOLLOWS)


func _take(names: Array[StringName]) -> void:
	for each in names:
		_shade.set_shader_parameter(each, _skin.get_shader_parameter(each))
