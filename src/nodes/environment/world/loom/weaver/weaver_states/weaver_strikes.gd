extends WeaverState
## down through the timber, whoever is under the tip dies

@export var takes := 0.08
@export var stays := 0.3

var _time := 0.0
var _from := 0.0


func _enter() -> void:
	_time = 0.0
	_from = weaver.spot.y - weaver.over * Weaver.TILE
	weaver.blow.strike(weaver.spot)


func update(delta: float) -> void:
	weaver.rise(delta)
	_time += delta
	var leg := weaver.striker
	var before := maxf(leg.foot.y, _from)
	leg.put(Vector2(weaver.spot.x, lerpf(_from, weaver.spot.y + weaver.deep * Weaver.TILE, minf(_time / takes, 1.0))))
	leg.glow = 1.0
	var wide := weaver.wide * Weaver.TILE
	var player := GameManager.get_player()
	if _time >= takes:
		weaver.shudder(-40.0)
		player.camera.shake(3.0, 0.16)
	if Rect2(weaver.to_global(Vector2(weaver.spot.x - wide * 0.5, before)), Vector2(wide, leg.foot.y - before)).intersects(player.body_rect()):
		player.die()


func _exit() -> void:
	weaver.striker.glow = 0.0
	weaver.striker.go_home(stays)


func _transition() -> int:
	return states.HANGS if _time >= takes else states.NONE
