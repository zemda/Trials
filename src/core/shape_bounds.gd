class_name ShapeBounds


static func of(body: CollisionObject2D) -> Rect2:
	var bounds := Rect2(body.global_position, Vector2.ZERO)
	for owner_id in body.get_shape_owners():
		var shape_transform := body.global_transform * body.shape_owner_get_transform(owner_id)
		for index in body.shape_owner_get_shape_count(owner_id):
			bounds = bounds.merge(shape_transform * body.shape_owner_get_shape(owner_id, index).get_rect())
	return bounds
