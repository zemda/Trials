class_name Scrap
extends WreckPiece
## wreckage that is only there to be seen, gone at the end of its line

const FADE_TICKS := 24.0

## nobody sees it before it sets out
@export var lurks := false


func follow(ticks: int) -> void:
	modulate.a = clampf((last_tick() - ticks) / FADE_TICKS, 0.0, 1.0)
	visible = modulate.a > 0.0 and (is_out(ticks) or not lurks)
	if visible:
		super(ticks)
