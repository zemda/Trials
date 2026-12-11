class_name RopeSettings
extends Resource
## Tuning of the swinging Rope. One resource is shared by every rope in the
## game (Rope.tscn), so the feel is the same everywhere.

@export_group("Swing")
## Gravity of the swing as a multiple of the player's own gravity. Above 1 the
## swing is quicker than a real pendulum of the same length.
@export_range(0.1, 4.0) var gravity_scale: float = 1.5
## Horizontal acceleration of move_left/move_right while hanging, px/s^2. Only
## its component along the swing counts, so pushing with the swing builds it up
## and pushing against it brakes.
@export_range(0.0, 3000.0) var pump_acceleration: float = 400.0
## Highest angle from the vertical that pumping can build, degrees. Kept under
## 90 so a pumped swing never goes slack at the top.
@export_range(10.0, 89.0) var max_swing_angle: float = 85.0
## How quickly energy above max_swing_angle (from a fast entry or from climbing
## during the swing) is taken away, 1/s.
@export_range(0.0, 30.0) var overswing_bleed: float = 5.0
## Air drag of the swing, 1/s; a free swing dies out over many swings.
@export_range(0.0, 5.0) var swing_damping: float = 0.04
## Speed of climb_rope_up/climb_rope_down along the rope, px/s.
@export_range(1.0, 1000.0) var climb_speed: float = 90.0
## How fast the hands are pulled onto the rope when grabbing it off-centre, px/s.
@export_range(1.0, 5000.0) var grab_pull_speed: float = 300.0

@export_group("Jump off")
## Added upward to the swing velocity when jumping off, px/s.
@export_range(0.0, 1000.0) var jump_up_speed: float = 230.0
## Added along the horizontal swing direction when jumping off: the horizontal
## swing speed times this gain, at most jump_forward_max (px/s).
@export_range(0.0, 2.0) var jump_forward_gain: float = 0.0
@export_range(0.0, 1000.0) var jump_forward_max: float = 0.0

@export_group("Grab")
## Radius around each link in which the player's body can grab the rope, px.
@export_range(1.0, 32.0) var grab_radius: float = 5.0
## Topmost link the hands can hold, counted from the anchor (link 0).
@export_range(0, 20) var top_grip_link: int = 2

@export_group("Simulation")
## Constraint solver passes per physics frame.
@export_range(1, 64) var solver_iterations: int = 12
## Share of its velocity a free rope point keeps each physics frame.
@export_range(0.5, 1.0) var free_damping: float = 0.99
## Tiles the free part of the rope cannot pass through.
@export_flags_2d_physics var world_collision_mask: int = 1
