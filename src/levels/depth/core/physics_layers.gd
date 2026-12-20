class_name PhysicsLayers
extends RefCounted

const HAZARDS := "Hazards"


static func mask_of(layer_name: String) -> int:
	for index in 32:
		if ProjectSettings.get_setting("layer_names/2d_physics/layer_%d" % (index + 1), "") == layer_name:
			return 1 << index
	return 0
