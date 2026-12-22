class_name LayeredMusic
extends AudioStreamSynchronized
## stream 0 plays while the world of the level stands, stream 1 while its WorldLaw lets time run

## seconds from stream 0 to stream 1
@export var rise := 0.03
@export var fall := 0.12


# straight, not equal power, both streams carry the same bass
func mix(share: float) -> void:
	set_sync_stream_volume(0, linear_to_db(1.0 - share))
	set_sync_stream_volume(1, linear_to_db(share))
