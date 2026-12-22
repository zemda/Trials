class_name Blink
extends Threshold
## a way into the next act: lids shut over the picture, it grinds in the dark and they open there

const LIDS := preload("res://assets/shaders/lids.gdshader")
const GRIND := preload("res://assets/effects_sounds/enemy/stone_grind.wav")

## side he has to look to, 0 takes him whichever way he looks
@export_range(-1, 1) var looking := 0
## s shut
@export var shut := 0.5


func _physics_process(delta: float) -> void:
	if looking == 0 or PlayerGaze.of(self).side == looking:
		super(delta)


func _go_dark() -> Dark:
	var lids := Dark.new(LIDS)
	lids.alone = Dark.OUT
	await LoadingScreen.go_dark(lids)
	var grind := AudioStreamPlayer.new()
	grind.stream = GRIND
	grind.bus = &"SFX"
	# goes with the lids, the act under them is changed
	lids.add_child(grind)
	grind.play()
	await get_tree().create_timer(shut, false, true).timeout
	return lids
