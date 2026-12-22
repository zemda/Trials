class_name BloodGlow
extends CanvasLayer
## rising blood he cannot see yet shows as a glow from the lower edge of the picture

## tiles under him at which the glow begins
@export var from := 22.0
## tiles under him at which it is full
@export var full := 12.0

@onready var _glow: CanvasItem = $Glow
@onready var _player: Player = GameManager.get_player()


func _process(_delta: float) -> void:
	var gap := INF
	for clock: FrontClock in get_tree().get_nodes_in_group(FrontClock.FRONTS):
		if not clock.area().has_point(_player.global_position):
			continue
		for front in clock.pieces:
			if front.travel.y < 0.0:
				gap = minf(gap, front.global_position.y - _player.global_position.y)
	_glow.modulate.a = clampf((from - gap / RoomClock.TILE) / (from - full), 0.0, 1.0)
