class_name Blink
extends Threshold
## a way into the next act: lids shut over the picture, it grinds in the dark and they open there

const LIDS := preload("res://assets/shaders/lids.gdshader")
const GRIND := preload("res://assets/effects_sounds/maps/statuary/knock.ogg")

## side he has to look to while he stands, 0 takes him whatever he does
@export_range(-1, 1) var looking := 0
## s shut
@export var shut := 0.5
## heard in the dark
@export var sound: AudioStream = GRIND
## seen in the dark, where this one stands
@export var vision: PackedScene


func _physics_process(delta: float) -> void:
	if looking == 0 or _player.is_on_floor() and PlayerGaze.of(self).side == looking:
		super(delta)


func _go_dark() -> Dark:
	var lids := Dark.new(LIDS)
	lids.alone = Dark.OUT
	await LoadingScreen.go_dark(lids)
	var heard := AudioStreamPlayer.new()
	heard.stream = sound
	heard.bus = &"SFX"
	# goes with the lids, the act under them is changed
	lids.add_child(heard)
	heard.play()
	if vision != null:
		var seen := vision.instantiate() as Node2D
		lids.add_child(seen)
		seen.global_position = global_position
	await get_tree().create_timer(shut, false, true).timeout
	return lids
