@abstract
class_name DepthLayer
extends DepthPlane


## every layer gets here before the first one builds
func prepare(_context: DepthContext) -> void:
	pass


@abstract func build(context: DepthContext) -> void
