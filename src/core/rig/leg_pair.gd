extends RefCounted
## Two straight legs: feet planted by the gait stepper on the ground, sprung towards the mode's targets in the air.
## A foot never gets further from its hip than the gait's reach and never sinks below the ground.

const Stepper := preload("res://core/rig/gait_stepper.gd")
const Settings := preload("res://core/rig/gait_settings.gd")
const Damped2 := preload("res://core/rig/spring2.gd")
const Probe := preload("res://core/rig/terrain_probe.gd")
const Intent := preload("res://core/rig/rig_intent.gd")

var stepper: Stepper
var feet := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var grounded := false

var _settings: Settings
var _facing := 1.0
var _free: Array[Damped2] = [Damped2.new(9.0, 0.6), Damped2.new(9.0, 0.6)]


func _init(settings: Settings, probe: Probe) -> void:
	_settings = settings
	stepper = Stepper.new(settings, probe)


func reset(hips: PackedVector2Array, facing: float) -> void:
	_facing = facing
	stepper.plant_all(hips, facing)
	grounded = true
	for i in 2:
		feet[i] = stepper.feet[i].position
		_free[i].snap(feet[i])


## Feet that touched down this tick.
func touched_down() -> int:
	return stepper.landed if grounded else 0


func update(intent: Intent, hips: PackedVector2Array, velocity: Vector2, ground_y: float, delta: float) -> void:
	if intent.facing != _facing:
		_facing = intent.facing
		_swap()
	if intent.feet == Intent.Feet.GROUND:
		if not grounded:
			for i in 2:
				stepper.feet[i].position = feet[i]
			stepper.land(hips, intent.facing)
			grounded = true
		stepper.step(hips, velocity, intent.facing, delta)
		for i in 2:
			feet[i] = stepper.feet[i].position
			_free[i].snap(feet[i])
		return
	if grounded:
		stepper.release()
		grounded = false
	var facing := Vector2(intent.facing, 1.0)
	for i in 2:
		_free[i].frequency = intent.foot_follow
		_free[i].value += velocity * delta
		var foot := _free[i].step(hips[i] + intent.foot_targets[i] * facing, delta)
		foot = hips[i] + (foot - hips[i]).limit_length(_settings.reach)
		feet[i] = Vector2(foot.x, minf(foot.y, ground_y))


## Turning round mirrors the hips, so each foot goes to the hip that is now beside it and the legs never cross.
func _swap() -> void:
	stepper.feet.reverse()
	_free.reverse()
	feet = PackedVector2Array([feet[1], feet[0]])
