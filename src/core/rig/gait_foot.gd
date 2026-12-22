class_name GaitFoot
extends RefCounted

signal set_down

const PEAK_EARLY := 0.8
## below 1 it is clear of the ground sooner and comes down steeper
const ROUND := 0.6
const HANG_RATE := 18.0
## how far below the floor a foot over a drop hangs (px)
const HANG := 1.0
## past this share of a swing its goal stays
const AIM_UNTIL := 0.75

var position := Vector2.ZERO
## both false over a drop
var stands := false
var swings := false
## the leg is too short to get here
var taut := false
var progress := 0.0
## x its goal was looked for at
var aim := INF
var hold := TerrainProbe.Contact.new()
var goal := TerrainProbe.Contact.new()

var _from := Vector2.ZERO
var _lift := 0.0
var _leaving := 0.0
var _arriving := 0.0


func stand_on(found: TerrainProbe.Contact) -> void:
	hold.keep(found)
	_come_down()


## how fast it already moves as it lifts and still moves as it comes down, 1 is the mean speed of the step
func swing_to(found: TerrainProbe.Contact, lift: float, leaving := 0.0, arriving := 0.0) -> void:
	_from = position
	_lift = maxf(lift - maxf(found.point.y - position.y, 0.0), 0.0)
	_leaving = leaving
	_arriving = arriving
	progress = 0.0
	goal.keep(found)
	aim = INF
	swings = true
	stands = false


## the ground carries it, in the middle of a step too
func ride(by: Vector2) -> void:
	if stands:
		position = hold.follow()
	elif swings:
		position += by
		_from += by
		aim += by.x
		if goal.carrier == null:
			goal.point += by


## from where it is now it bends to another place
func redirect(found: TerrainProbe.Contact) -> void:
	var along := _along(progress)
	_from += (goal.point - found.point) * along / (1.0 - along)
	goal.keep(found)
	aim = INF


func swing(amount: float) -> void:
	progress += amount
	if progress > 0.999:
		var reached := goal
		goal = hold
		hold = reached
		_come_down()
		set_down.emit()
		return
	var up := _lift * pow(sin(PI * pow(progress, PEAK_EARLY)), ROUND)
	position = _from.lerp(goal.follow(), _along(progress)) - Vector2(0.0, up)


func _along(u: float) -> float:
	return u * u * (3.0 - 2.0 * u) + u * (1.0 - u) * (_leaving * (1.0 - u) - _arriving * u)


func hang(place: Vector2, carried: Vector2, delta: float) -> void:
	lift_off()
	position = (position + carried).lerp(place, 1.0 - exp(-HANG_RATE * delta))


func lift_off() -> void:
	stands = false
	swings = false
	hold.carrier = null


func _come_down() -> void:
	stands = hold.carrier != null
	swings = false
	position = hold.follow()
