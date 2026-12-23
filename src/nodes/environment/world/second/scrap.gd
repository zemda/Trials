class_name Scrap
extends WreckPiece

const FADE_TICKS := 24.0

## nobody sees it before it sets out
@export var lurks := false


func follow(ticks: int) -> void:
	modulate.a = clampf((last_tick() - ticks) / FADE_TICKS, 0.0, 1.0)
	visible = modulate.a > 0.0 and (is_out(ticks) or not lurks)
	if visible:
		super(ticks)
