class_name TileSkin
extends Resource

## Tileable texture for the inside of solid ground.
@export var fill: Texture2D
@export var tint := Color.WHITE
## What the fill fades to deep inside big masses.
@export var deep := Color.BLACK
## Share of the fill that still shows in the middle of big masses.
@export_range(0.0, 1.0) var core := 0.3
## What the ground stands in, torn at its top. Comes again to the side, not downwards.
@export var foot: Texture2D
## World y of its top.
@export var foot_top := 0.0
## How far into the rock the fill shows before it fades out, in cells.
@export var reach := 3
## Paint this much redder than blue is lamplight, it shows however deep it lies. 1 for none.
@export_range(0.0, 1.0) var glow := 1.0
@export var outline := Color.WHITE
## 16 px wide variants side by side, placed on every walkable top edge.
@export var lip: Texture2D
## Rows of the lip that sit above the edge line.
@export var lip_above := 0
## 16 px wide variants side by side, placed under ceilings.
@export var under: Texture2D
## Rows of the under piece that sit inside the rock above the bottom edge.
@export var under_inside := 0
