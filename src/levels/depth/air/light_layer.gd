class_name LightLayer
extends DepthLayer


func build(context: DepthContext) -> void:
	for fixture: Fixture in find_children("*", "Fixture", false, false):
		fixture.attach(context.grid)
