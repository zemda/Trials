class_name MouthFolds
extends MouthLook
## lips of many folds, each one drawn out from under the next

## cells side by side, the innermost first, the tip of each at its right end
@export var sheet: Texture2D
@export var folds := 6
## px of the sheet above the way he runs on
@export var above := 2.0


func _draw() -> void:
	var half := _mouth.wide * Mouth.CELL * 0.5
	var cell := Vector2(sheet.get_width() / float(folds), sheet.get_height())
	for side: float in [-1.0, 1.0]:
		draw_set_transform(Vector2(side * half, _shake * side), 0.0, Vector2(-side, 1.0))
		for index in folds:
			var tip := roundf(lerpf(DRAWN_BACK, half * (folds - index) / folds, _shut))
			var long := minf(tip, cell.x)
			var part := Rect2(cell.x * (index + 1) - long, 0.0, long, cell.y)
			draw_texture_rect_region(sheet, Rect2(Vector2(tip - long, -above), part.size), part)
