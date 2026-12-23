class_name LayeredMusic
extends AudioStreamSynchronized
## stream 0 plays while the world of the level stands, stream 1 while its WorldLaw lets time run

## seconds from stream 0 to stream 1
@export var rise := 0.03
@export var fall := 0.12
## stream 1 is a part of the piece that joins stream 0
@export var joins := false
## db stream 0 gives way to it
@export_range(-12.0, 0.0, 0.5) var yields := 0.0


# straight, not equal power, both streams carry the same bass
func mix(share: float) -> void:
	set_sync_stream_volume(0, yields * share if joins else linear_to_db(1.0 - share))
	set_sync_stream_volume(1, linear_to_db(share))
