extends TrialsTest


func _edge(period_y: float) -> ViewEdgeLayer:
	var piece := PackedScene.new()
	piece.pack(Node2D.new())
	var layer := ViewEdgeLayer.new()
	layer.piece_scene = piece
	layer.count = 3
	layer.period_y = period_y
	layer.band = Vector2.ZERO
	layer.drift = 0.0
	get_tree().root.add_child(layer)
	return layer


func test_edge_pieces_stay_in_the_world_when_the_view_climbs() -> void:
	var layer := _edge(640.0)
	var viewport := get_tree().root
	viewport.canvas_transform = Transform2D(0.0, Vector2(0.0, -100.0))
	layer._process(0.0)
	var first := (layer.get_child(0) as Node2D).position.y
	viewport.canvas_transform = Transform2D(0.0, Vector2(0.0, -140.0))
	layer._process(0.0)
	var moved := (layer.get_child(0) as Node2D).position.y - first
	check_near(moved, 0.0, 0.01, "piece scrolls with the world, not the view")
	viewport.canvas_transform = Transform2D.IDENTITY
	layer.queue_free()


func test_edge_pieces_without_a_period_follow_the_view() -> void:
	var layer := _edge(0.0)
	var viewport := get_tree().root
	viewport.canvas_transform = Transform2D.IDENTITY
	layer._process(0.0)
	var first := (layer.get_child(0) as Node2D).position.y
	viewport.canvas_transform = Transform2D(0.0, Vector2(0.0, -140.0))
	layer._process(0.0)
	check_near((layer.get_child(0) as Node2D).position.y - first, 140.0, 0.01, "pinned piece follows the view")
	viewport.canvas_transform = Transform2D.IDENTITY
	layer.queue_free()
