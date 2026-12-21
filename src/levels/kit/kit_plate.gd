class_name KitPlate
extends DepthPlane

## where the copies sit between the play plane and the back of the ground, back one first
const STEPS: Array[float] = [0.4, 0.2]
## behind the art and the ground, in front of the ground's own depth
const PLATE_Z := -1

var _sources: Array[Sprite2D] = []


## darker copies of static art that sink into the level like the ground does
static func attach(owner: Node2D, kit: MapKit, depth: DepthDressing, sources: Array[Sprite2D]) -> void:
	for step in STEPS:
		var plate := KitPlate.new()
		plate.depth_scale = lerpf(1.0, depth.back_scale, step)
		plate.show_behind_parent = true
		plate.z_index = PLATE_Z
		plate.modulate = kit.plate_tint.lerp(Color.BLACK, step)
		plate._sources = sources
		owner.add_child.call_deferred(plate)


func _ready() -> void:
	for source in _sources:
		var copy := Sprite2D.new()
		copy.texture = source.texture
		copy.texture_repeat = source.texture_repeat
		copy.centered = source.centered
		copy.offset = source.offset
		copy.flip_h = source.flip_h
		copy.flip_v = source.flip_v
		copy.region_enabled = source.region_enabled
		copy.region_rect = source.region_rect
		copy.transform = source.global_transform
		add_child(copy)
	_sources = []
	super()
