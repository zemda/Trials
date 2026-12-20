extends MasterChain


func _ready() -> void:
	create_chain()
	for segment in segments:
		segment.add_to_group("Chain")
		MapKit.dress(segment.get_node("Sprite2D"), MapKit.CHAIN_LINK)
