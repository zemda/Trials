extends PlayerState
## somebody else moves him: his keys do nothing and nothing touches him until he is launched

var _layer := 0
var _mask := 0


func _enter() -> void:
	player.hook.let_go()
	player.is_carried = true
	player.untouchable = true
	_layer = player.collision_layer
	_mask = player.collision_mask
	player.collision_layer = 0
	player.collision_mask = 0
	player.abilities.suppress(true)


func _exit() -> void:
	player.collision_layer = _layer
	player.collision_mask = _mask
	player.is_carried = false
	player.untouchable = false
	player.abilities.suppress(false)
