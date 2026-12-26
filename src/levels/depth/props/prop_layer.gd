class_name PropLayer
extends DepthLayer

@export var rules: Array[PropRule] = []

var pacer: FramePacer
var _context: DepthContext
var _claimed := {}


func build(context: DepthContext) -> void:
	_context = context
	for rule in rules:
		pacer = FramePacer.new(self) if context.pacer == null else context.pacer
		await rule.place(context, self)
		if context.pacer == null:
			await get_tree().process_frame


func has_claimed(spots: Array[Vector3i]) -> bool:
	return spots.any(func(spot: Vector3i) -> bool: return _claimed.has(spot))


func claim(spots: Array[Vector3i]) -> void:
	for spot in spots:
		_claimed[spot] = true


func spawn(scene: PackedScene, at: Vector2) -> Node2D:
	var prop := scene.instantiate() as Node2D
	prop.position = at
	if prop is ForegroundFade:
		prop.watch = _context.watch
	add_child(prop)
	return prop
