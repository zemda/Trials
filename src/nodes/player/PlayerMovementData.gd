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
## Seconds a press of the rope key is remembered, so a press just before reaching a rope still grabs it.
@export_range(0.0, 0.5, 0.01) var rope_grab_buffer: float = 0.15
