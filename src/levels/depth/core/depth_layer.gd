@abstract
class_name DepthLayer
extends DepthPlane


## every layer gets here while the level is still coming in
func begin(_context: DepthContext) -> void:
	pass


## every layer gets here before the first one builds
func prepare(_context: DepthContext) -> void:
	pass


@abstract func build(context: DepthContext) -> void
