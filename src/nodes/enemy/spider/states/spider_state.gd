class_name SpiderState
extends FSMState

var spider: Spider


func enter() -> void:
	spider = host
	spider.state_time = 0.0
	spider.state_ticks = 0
	super()


func _rest() -> int:
	return states[spider.rest_state()]


## Where it walks on from here, the rear legs on that side lead the first step.
func _pick_lead() -> void:
	if spider.patrols():
		spider.legs.lead(spider.direction)
