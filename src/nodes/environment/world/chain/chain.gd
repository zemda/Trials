extends MasterChain


@onready var _dress: KitDress = $KitDress


func _ready() -> void:
	create_chain()
	for segment in segments:
		segment.add_to_group("Chain")
		var link: Sprite2D = segment.get_node("Sprite2D")
		link.texture = _dress.texture(link.texture)
