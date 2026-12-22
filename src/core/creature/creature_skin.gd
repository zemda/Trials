class_name CreatureSkin
extends CanvasGroup
## all creatures beside each other in one group, its shader gives them the light and the edge of the map

const SHADER := preload("res://assets/shaders/creature_skin.gdshader")
const NAME := "CreatureSkin"
## bodies whose edges the shader can keep apart
const BANDS := 8
## how far outside the view a body still moves (px)
const MARGIN := Vector2(210.0, 120.0)
## how far outside a body its shader draws, and how far it looks (px)
const LINE := 2.0
const REACH := 14.0
## how bright flesh in full light is in every map, 45 steps of lightness
const LIT := 0.1455

var crumbs: Crumbs
## its bodies light and darken what is behind them, those of a ghost do not
var lit := true
## the colour of that light
var life := Color.WHITE

var _bodies := 0
var _view := Rect2()
var _seen_at := -1


## the one where the creature stands in the tree, so it is drawn where the creature would be
static func of(host: Node) -> CreatureSkin:
	var parent := host.get_parent()
	var skin := parent.get_node_or_null(NAME) as CreatureSkin
	if skin == null:
		skin = CreatureSkin.new()
		skin.name = NAME
		parent.add_child(skin)
		parent.move_child(skin, host.get_index())
		skin.dress(host)
	return skin


## one of its own for a ghost, above whatever tints or moves its root
static func for_ghost(root: CanvasItem) -> CreatureSkin:
	var skin := CreatureSkin.new()
	skin.top_level = true
	skin.z_as_relative = false
	skin.z_index = GhostWorldPlayback.Z_INDEX
	skin.visibility_layer = PlayShapes.SHADOWLESS
	skin.lit = false
	root.add_child(skin)
	skin.dress(root)
	return skin


func _ready() -> void:
	fit_margin = LINE
	clear_margin = REACH
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_transform = Transform2D.IDENTITY
	crumbs = Crumbs.new(self)


func _physics_process(delta: float) -> void:
	if crumbs.are_flying():
		crumbs.step(delta)


func dress(place: Node) -> void:
	var look := ShaderMaterial.new()
	look.shader = SHADER
	material = look
	_give(look, &"edge", MapKit.edge_of(place))
	var level := LevelManager.of(place)
	if level == null:
		return
	var kit := level.kit()
	if kit != null and kit.block_skin != null:
		_give(look, &"fill_tint", kit.block_skin.tint)
		look.set_shader_parameter(&"fill", kit.block_skin.fill)
	var theme := level.map_theme()
	if theme != null:
		_give(look, &"dusk", Color.WHITE / theme.light_tint)
	var light := level.place_light
	if light != null:
		var line := theme.kit.edge_color() if theme != null and theme.kit != null else Color.WHITE
		_give(look, &"light", light.on_creatures if light.on_creatures.a > 0.0 else _lit(_lit(light.light).lerp(_lit(line), 0.5)))
		_give(look, &"shade", light.shade)
		life = light.life_color()
		_give(look, &"life", life)


## the hue of the map, as bright in all of them
static func _lit(hue: Color) -> Color:
	var straight := hue.srgb_to_linear()
	return (straight * (LIT / straight.get_luminance())).linear_to_srgb()


func next_band() -> int:
	_bodies += 1
	return _bodies % BANDS


func sees(place: Vector2) -> bool:
	var tick := Engine.get_physics_frames()
	if tick != _seen_at:
		_seen_at = tick
		_view = DepthPlane.view_rect(get_viewport()).grow_individual(MARGIN.x, MARGIN.y, MARGIN.x, MARGIN.y)
	return _view.has_point(place)


func _give(look: ShaderMaterial, key: StringName, color: Color) -> void:
	look.set_shader_parameter(key, Vector3(color.r, color.g, color.b))
