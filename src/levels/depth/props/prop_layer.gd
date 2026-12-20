class_name PropLayer
extends DepthPlane

@export var rules: Array[PropRule] = []


func build(context: DepthContext) -> void:
	for rule in rules:
		await rule.place(context, self)
		await get_tree().process_frame
