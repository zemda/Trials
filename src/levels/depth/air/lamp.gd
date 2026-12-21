class_name Lamp
extends Fixture

const MAX_CHAIN := 220.0
const MAX_POST := 120.0
## px the chain runs on into the rock, the light plane slides against the tiles by less
const HOLD := 16.0

@onready var _chain: Sprite2D = $Chain
@onready var _post: Support = $Post


## hangs on a chain from the ceiling, without one in reach it stands on a post
func attach(grid: SolidGrid) -> void:
	var ceiling := grid.ceiling_over(position, MAX_CHAIN)
	var ground := grid.floor_under(position, MAX_POST)
	_chain.visible = ceiling < INF
	_post.visible = not _chain.visible and ground < INF
	if _chain.visible:
		var length := position.y - ceiling + HOLD
		_chain.region_rect = Rect2(0.0, -length, _chain.region_rect.size.x, length)
		_chain.position.y = -length
	elif _post.visible:
		_post.length = ground - position.y - _post.position.y
	else:
		push_warning("%s at %s hangs on nothing" % [name, position])
