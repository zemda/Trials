class_name PlayerGlow
extends PointLight2D
## the small light that keeps the player readable in a dark level

const RADIUS := 44.0


static func ensure(player: Player) -> void:
	if player.has_node("PlayerGlow"):
		return
	var glow := PlayerGlow.new()
	glow.name = "PlayerGlow"
	player.add_child(glow)


func _init() -> void:
	texture = LightDisc.texture()
	texture_scale = LightDisc.scale_for(RADIUS)
	color = Color(0.8, 0.85, 1.0)
	energy = 0.5
