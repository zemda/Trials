class_name LegPair
extends RefCounted
## Two straight legs: feet planted by the gait stepper on the ground, sprung towards the mode's targets in the air.
## A foot never gets further from its hip than the gait's reach, never lower under it than the leg's rest length and
## never sinks below the ground.


var stepper: GaitStepper
var feet := PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
var grounded := false

var _settings: GaitSettings
var _facing := 1.0
var _free: Array[RigSpringVector] = [RigSpringVector.new(9.0, 0.6), RigSpringVector.new(9.0, 0.6)]


func _init(settings: GaitSettings, probe: TerrainProbe) -> void:
	_settings = settings
	stepper = GaitStepper.new(settings, probe)


func reset(hips: PackedVector2Array, facing: float) -> void:
	_facing = facing
	stepper.plant_all(hips, facing)
	grounded = true
	for i in 2:
		feet[i] = stepper.feet[i].position
		_free[i].snap(feet[i])


func update(intent: RigIntent, hips: PackedVector2Array, velocity: Vector2, ground_y: float, delta: float) -> void:
	if intent.facing != _facing:
		_facing = intent.facing
		_swap()
	if intent.feet == RigIntent.Feet.GROUND:
		if not grounded:
			for i in 2:
				stepper.feet[i].position = feet[i]
			stepper.land(hips, intent.facing)
			grounded = true
		stepper.step(hips, velocity, intent.facing, delta)
		for i in 2:
			feet[i] = _within_leg(stepper.feet[i].position, hips[i])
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
		foot = _within_leg(hips[i] + (foot - hips[i]).limit_length(_settings.reach), hips[i])
		feet[i] = Vector2(foot.x, minf(foot.y, ground_y))


func _within_leg(foot: Vector2, hip: Vector2) -> Vector2:
	return Vector2(foot.x, minf(foot.y, hip.y + _settings.drop))


## Turning round mirrors the hips, so each foot goes to the hip that is now beside it and the legs never cross.
func _swap() -> void:
	stepper.swap()
	_free.reverse()
	feet = PackedVector2Array([feet[1], feet[0]])
