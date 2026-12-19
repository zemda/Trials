extends Resource
## How a two-legged figure walks: leg lengths, stance and how stride and cadence grow with speed.

## Longest a leg gets from hip to sole (px).
@export var reach := 12.0
## Horizontal foot offset from its hip when standing, near and far foot, in facing space (px).
@export var stance := PackedFloat32Array([2.0, -2.0])
## Body travel per full cycle of both feet, at walking and at top speed (px).
@export var stride_walk := 18.0
@export var stride_run := 44.0
## Share of the cycle a foot spends on the ground at walking and at top speed; under 0.5 gives a flight phase.
@export var contact_walk := 0.62
@export var contact_run := 0.34
@export var walk_speed := 40.0
@export var run_speed := 220.0
## Below this speed the feet only settle back into stance (px/s).
@export var still_speed := 12.0
## How far a resting foot may drift from its stance place before it steps back (px).
@export var settle_tolerance := 1.5
@export var settle_time := 0.11
@export var step_height_walk := 2.0
@export var step_height_run := 4.0
## How far from its stance place a foot may come down on landing (px).
@export var land_spread := 7.5
## How far below the hip the ground is searched for a foothold (px).
@export var probe_depth := 16.0


func speed_ratio(speed: float) -> float:
	return clampf((speed - walk_speed) / (run_speed - walk_speed), 0.0, 1.0)


func leg_length() -> float:
	return reach
