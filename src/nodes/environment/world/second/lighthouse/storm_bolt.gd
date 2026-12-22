class_name StormBolt
extends StrikeLook
## the trunk, every strike shows another stretch of one long sheet
## its leader shows the stretch of the next one and glows up till it strikes

## px between two places where boughs come off
const STEP := 160
## so many of them lie between two strikes
const STRIDE := 3

## px it is seen above its upper end
@export var overhead := 0.0
@export var shake_strength := 3.0
@export var shake_time := 0.25

@onready var _trunk: Sprite2D = $Trunk
@onready var _leader: Sprite2D = $"../Leader"
@onready var _light: Sprite2D = $Light
@onready var _drops: CaughtSwarm = $Drops


func _ready() -> void:
	super()
	_piece.struck.connect(func() -> void: GameManager.get_player().camera.shake(shake_strength, shake_time))
	_piece.charged.connect(func(share: float) -> void: _leader.modulate.a = share)
	visibility_changed.connect(func() -> void: _leader.visible = not visible)
	(_drops.material as ShaderMaterial).set_shader_parameter(&"trunk", global_position.x)


func fit(extent: Vector2) -> void:
	for sprite: Sprite2D in [_trunk, _leader, _light]:
		sprite.region_rect.size.y = extent.y + overhead
		sprite.position.y = -extent.y / 2.0 - overhead


func _turn_to(strike: int) -> void:
	_show(_trunk, strike)
	_show(_leader, strike + 1)


func _show(sprite: Sprite2D, strike: int) -> void:
	var sheet := sprite.texture.get_height()
	var foot := sheet - strike * STRIDE * STEP % sheet
	sprite.region_rect.position.y = fposmod(foot - sprite.region_rect.size.y, sheet)
	sprite.flip_h = strike % 2 == 1
