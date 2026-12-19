extends MasterChain


func _ready() -> void:
	create_chain()
	for segment in segments:
		segment.add_to_group("Chain")
