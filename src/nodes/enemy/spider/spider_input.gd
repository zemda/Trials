class_name SpiderInput
extends CreatureInput

enum Kind { LETHAL = 1 }

var tilt := 0.0
var feet := PackedVector2Array()
var bends := PackedFloat32Array()
var free := 0
var bumps := 0
var silk: SpiderSilk


func _init() -> void:
	feet.resize(SpiderLegs.COUNT)
	bends.resize(SpiderLegs.COUNT)
