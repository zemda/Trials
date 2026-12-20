extends Resource
## How the legs step and look. The rig takes one, so another walk is another resource.

const Settings := preload("res://core/rig/gait_settings.gd")

@export var gait: Settings
## Which way and how far a knee bends out, in cells. Zero draws straight legs.
@export var knee := Vector2(1.0, -0.2)
## Only the lifted foot's leg bends, the one on the ground stays straight.
@export var knee_lifted_only := false
## Fewest cells between the feet on the ground, so the legs never draw as one.
@export var feet_apart := 3
## A lifted foot stays on its short leg instead of floating off it, and passes the other foot instead of hopping
## round it.
@export var joined_feet := false
## Furthest a foot is drawn from its hip, in cells, so the short legs stay under the body. 0 for no limit.
@export var spread := 0
## How much the body sinks onto each footfall and rises between them, 0 keeps it level.
@export_range(0.0, 1.0) var bob := 1.0
