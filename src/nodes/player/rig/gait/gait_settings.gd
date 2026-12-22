class_name GaitSettings
extends Resource
## between walk and run everything grows with the speed

@export var walk_speed := 50.0
@export var run_speed := 220.0
## below this the feet only settle under the body (px/s)
@export var still_speed := 12.0
## body travel per cycle of both feet (px)
@export var stride_walk := 22.0
@export var stride_run := 51.3
## how far ahead a foot comes down and behind it lifts off (px)
@export var reach_walk := 5.5
@export var reach_run := 5.2
## how far the steps of a run fall behind the body (px)
@export var trail_run := 0.6
@export var lift_walk := 2.6
@export var lift_run := 4.0
## share of the standing width left between the feet, and between the hips at full speed
@export_range(0.0, 1.0) var track := 0.35
@export_range(0.0, 1.0) var hips_run := 0.57
## how far the hips sink onto a step and rise between two (px)
@export var dip_run := 0.7
@export var rise_run := 0.8
@export var dip_walk := 0.4
@export var tall_run := 1.3
@export_group("Standing")
@export var settle_time := 0.13
@export var settle_lift := 2.2
@export var settle_tolerance := 0.6
## pushed along faster than this he gives way in steps this long (px/s, px)
@export var drift_speed := 1.0
@export var drift_step := 7.0
@export_group("Braking")
@export var brake_time := 0.07
## how much further ahead the front foot goes to stop a run and to turn one round (px)
@export var brace_stop := 4.0
@export var brace_turn := 6.5
@export var brace_tolerance := 2.0
@export var brace_time := 0.12
@export_group("")
## how far from its standing place a foot may land (px)
@export var land_spread := 6.0
## how far a foot gets from its hip, the longest leg of the old sprite (px)
@export var leg_reach := 11.55
## deepest below the floor a foot still finds ground (px)
@export var drop := 8.0
## how much one step differs from the next
@export_range(0.0, 0.5) var variation := 0.12


func pace(speed: float) -> float:
	return clampf((speed - walk_speed) / (run_speed - walk_speed), 0.0, 1.0)
