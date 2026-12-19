class_name SpiderMode
extends RefCounted
## What a spider does with its thread. The crawling states ask it when to come down, and the tense asks it how.

var name := ""


## Whether the mode works from the place the spider starts on.
func fits(_spider: Spider, _map: TileMapLayer) -> bool:
	return true


## Sets up what the mode needs once the spider stands on its surface, false if it cannot.
func prepare(_spider: Spider, _map: TileMapLayer) -> bool:
	return true


func patrols() -> bool:
	return false


func swings() -> bool:
	return false


## The state a crawling spider goes to next, or NONE. `walking` is whether it is under way.
func sense(_spider: Spider, _walking: bool) -> StringName:
	return &"NONE"


## How far the strand it lets fall while it tenses may reach.
func reach(_spider: Spider) -> float:
	return 0.0


func probe_depth(_spider: Spider, limit: float) -> float:
	return limit


## Starts the descent at the end of the tense, false to call it off.
func launch(_spider: Spider) -> bool:
	return false
