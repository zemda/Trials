class_name PropLayer
extends DepthLayer

@export var rules: Array[PropRule] = []

var pacer: FramePacer
var _context: DepthContext


func build(context: DepthContext) -> void:
	_context = context
	for rule in rules:
		pacer = FramePacer.new(self)
		await rule.place(context, self)
		await get_tree().process_frame


func spawn(scene: PackedScene, at: Vector2) -> Node2D:
	var prop := scene.instantiate() as Node2D
	prop.position = at
	if prop is ForegroundFade:
		prop.watch = _context.watch
	add_child(prop)
	return prop
