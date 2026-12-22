class_name PlayShapes
extends SubViewport
## The player, creatures and things as the light sees them, it lays their shadows on the world behind.
## What should throw none (a glow, a fog, a ghost) gets visibility layer 2.

const LAYER := 1
const SHADOWLESS := 2
## how deep the shadows of what is just outside the view still count
const REACH_DEPTH := 0.2
const FADE := 24.0

var _slope := Vector2.ZERO
var _level: Node2D
var _targets: Array[ShaderMaterial] = []
var _picture := Transform2D.IDENTITY


func _init() -> void:
	disable_3d = true
	transparent_bg = true
	gui_disable_input = true
	canvas_cull_mask = LAYER
	canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	render_target_update_mode = SubViewport.UPDATE_ALWAYS


## the ground is left out, its shadows come from the grid
func setup(context: DepthContext, shadowless: Array[Node]) -> void:
	_level = context.level
	_slope = context.light.slope
	world_2d = _level.get_world_2d()
	for node in shadowless:
		if node is CanvasItem:
			node.visibility_layer = SHADOWLESS


## see DepthDressing.hang
func hang(picture: Transform2D) -> void:
	_picture = picture


func lay_on(target: ShaderMaterial) -> void:
	target.set_shader_parameter(&"shapes", get_texture())
	_targets.append(target)


func _enter_tree() -> void:
	RenderingServer.frame_pre_draw.connect(_follow_view)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_follow_view)


func _follow_view() -> void:
	var view := _picture * DepthPlane.view_rect(_level.get_viewport())
	var half := view.size * 0.5
	var before := (half + _slope).max(Vector2.ZERO) * REACH_DEPTH + Vector2.ONE * FADE
	var behind := (half - _slope).max(Vector2.ZERO) * REACH_DEPTH + Vector2.ONE * FADE
	size = size.max(Vector2i((view.size + before + behind).ceil()) + Vector2i.ONE)
	var base := (view.position - before).floor()
	canvas_transform = Transform2D(0.0, -base) * _picture
	for target in _targets:
		target.set_shader_parameter(&"shapes_base", base)
