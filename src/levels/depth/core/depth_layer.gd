@abstract
class_name DepthLayer
extends DepthPlane


## what other layers have to know of this one, all layers get here before the first one builds
func prepare(_context: DepthContext) -> void:
	pass


## runs once from DepthDressing with the layer hidden, may wait for frames
@abstract func build(context: DepthContext) -> void
