class_name RopeSettings
extends Resource

@export_group("Swing")
## times the player's gravity while swinging
@export_range(0.1, 4.0) var gravity_scale: float = 1.5
@export_range(0.0, 3000.0) var pump_acceleration: float = 400.0
## pumping stops adding energy past this angle, degrees
@export_range(10.0, 89.0) var max_swing_angle: float = 85.0
## how fast a swing over max_swing_angle loses the extra energy, 1/s
@export_range(0.0, 30.0) var overswing_bleed: float = 5.0
@export_range(0.0, 5.0) var swing_damping: float = 0.04
@export_range(1.0, 1000.0) var climb_speed: float = 90.0
## how fast off-centre hands get pulled onto the rope, px/s
@export_range(1.0, 5000.0) var grab_pull_speed: float = 300.0

@export_group("Jump off")
@export_range(0.0, 1000.0) var jump_up_speed: float = 230.0
## share of the horizontal swing speed added on jump-off, capped by jump_forward_max
@export_range(0.0, 2.0) var jump_forward_gain: float = 0.0
@export_range(0.0, 1000.0) var jump_forward_max: float = 0.0

@export_group("Grab")
@export_range(1.0, 32.0) var grab_radius: float = 12.0
## highest link the hands can hold, 0 is the anchor
@export_range(0, 20) var top_grip_link: int = 2

@export_group("Simulation")
## short ropes only
@export_range(1, 64) var solver_iterations: int = 12
## velocity a free point keeps every 1/60 s
@export_range(0.5, 1.0) var free_damping: float = 0.99
@export_flags_2d_physics var world_collision_mask: int = 1
