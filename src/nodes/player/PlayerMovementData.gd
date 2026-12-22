class_name PlayerMovementData
extends Resource

@export_range(1.0, 1000.0) var speed: float = 115.0
@export_range(-1000.0, 1000.0) var jump_velocity: float = -250.0
@export_range(1.0, 10000.0) var friction: float = 1300.0
@export_range(1.0, 10000.0) var acceleration: float = 1200.0
@export_range(0.0, 100.0) var gravity_scale: float = 1.0
@export_range(1.0, 10000.0) var air_resistance: float = 100.0
@export_range(1.0, 10000.0) var air_acceleration: float = 300.0
## Seconds after walking off an edge in which a jump still works. 0 turns it off.
@export_range(0.0, 0.5, 0.01) var coyote_time: float = 0.1
## Seconds a press of the rope key is remembered, so a press just before reaching a rope still grabs it
@export_range(0.0, 0.5, 0.01) var rope_grab_buffer: float = 0.15
## Seconds after sliding off a wall in which a wall jump still works
@export_range(0.0, 0.5, 0.01) var wall_jump_grace: float = 0.1

@export_group("Dash")
@export_range(16.0, 320.0, 1.0) var dash_distance: float = 96.0
@export_range(0.05, 0.5, 0.01) var dash_duration: float = 0.15
## share of the dash speed kept when it ends
@export_range(0.0, 1.0, 0.05) var dash_end_momentum: float = 0.35
## seconds after a dash before the ground refills it, stops chained ground dashes
@export_range(0.0, 1.0, 0.01) var dash_cooldown: float = 0.2
@export_range(0.0, 0.5, 0.01) var dash_buffer: float = 0.1

@export_group("Glide")
@export_range(10.0, 300.0, 1.0) var glide_fall_speed: float = 60.0
@export_range(0.0, 1.0, 0.05) var glide_gravity_scale: float = 0.35
## how hard opening the cloak brakes a fast fall
@export_range(200.0, 6000.0, 50.0) var glide_brake: float = 2400.0
@export_range(50.0, 600.0, 5.0) var glide_speed: float = 200.0
@export_range(100.0, 5000.0, 50.0) var glide_acceleration: float = 900.0
@export_range(50.0, 5000.0, 50.0) var glide_resistance: float = 500.0
## wind pushes this many times harder on the cloak
@export_range(1.0, 8.0, 0.1) var glide_wind_scale: float = 2.6
@export_range(50.0, 600.0, 10.0) var glide_rise_speed: float = 240.0
@export_range(50.0, 800.0, 10.0) var glide_wind_speed: float = 320.0
## seconds a jump pressed just before a glide lands still counts
@export_range(0.0, 0.5, 0.01) var jump_buffer: float = 0.1

@export_group("Slam")
@export_range(0.0, 0.4, 0.01) var slam_windup: float = 0.08
@export_range(200.0, 1400.0, 10.0) var slam_speed: float = 680.0
@export_range(0.0, 0.4, 0.01) var slam_land_lag: float = 0.1
@export_range(0.0, 0.3, 0.01) var slam_buffer: float = 0.08
## px from the feet, sideways, in which cracked blocks break
@export_range(8.0, 64.0, 1.0) var slam_break_reach: float = 20.0
## px from the feet in which ground enemies get knocked back
@export_range(16.0, 200.0, 2.0) var slam_shockwave_reach: float = 72.0
@export_range(0.0, 600.0, 10.0) var slam_knockback: float = 220.0
## upward speed after bouncing off an enemy's head
@export_range(100.0, 800.0, 10.0) var slam_bounce_speed: float = 440.0
## a spring launches a slamming player this many times faster
@export_range(1.0, 2.5, 0.05) var slam_spring_boost: float = 1.35


## seconds from the take-off back to the same height
func full_jump_time() -> float:
	return -2.0 * jump_velocity / _gravity()


## px above the take-off, `time` seconds after it
func jump_height_after(time: float) -> float:
	return -(jump_velocity + _gravity() * time / 2.0) * time


func _gravity() -> float:
	return float(ProjectSettings.get_setting("physics/2d/default_gravity")) * gravity_scale
