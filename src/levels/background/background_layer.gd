class_name BackgroundLayer
extends Resource

## its top and bottom rows run on above and below it
@export var texture: Texture2D
## rows from the top that repeat above the picture, for trunks or towers that never end
@export_range(1, 512) var loop_rows := 1
## 0 stays on the screen, 1 moves with the level
@export var scroll := Vector2(0.1, 0.05)
## stays put among the stars, whatever the sky's parallax is, so scroll is ignored
@export var pinned_to_sky := false
## top left corner of the texture while the camera looks at the world origin
@export var offset := Vector2.ZERO
@export var repeat := true
## px per second
@export var drift := 0.0
## 0 to 1, how much a lightning flash lights it
@export_range(0.0, 1.0) var lit_by_flash := 0.0
## left out unless the depth setting is full, for layers that only add distance
@export var full_depth_only := false
