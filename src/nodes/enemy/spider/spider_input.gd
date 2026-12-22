class_name SpiderInput
extends CreatureInput
## a spider also tells how it is turned, where its feet are and what silk it has out

enum Kind { LETHAL = 1 }

## how it is turned against a floor (rad)
var tilt := 0.0
var feet := PackedVector2Array()
## which way each knee bends, see SpiderLegRig.knee()
var bends := PackedFloat32Array()
## a bit for every foot that holds on to nothing
var free := 0
## goes up when it bumps into somebody
var bumps := 0
var silk: SpiderSilk


func _init() -> void:
	feet.resize(SpiderLegs.COUNT)
	bends.resize(SpiderLegs.COUNT)
