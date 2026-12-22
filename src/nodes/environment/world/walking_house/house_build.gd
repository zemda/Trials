class_name HouseBuild
extends Resource

@export var body: Texture2D
@export var lights: Texture2D
@export var flank: Texture2D
## middle of the floor in the picture
@export var floor_spot := Vector2(128.0, 128.0)
## from the floor up to what he runs on
@export var ridge := 112.0
## ends of the ridge, from the middle
@export var deck := Vector2(-96.0, 96.0)
@export var wall := 92.0
@export var eave := 56.0
@export_group("Legs")
@export var thigh: Texture2D
@export var shin: Texture2D
@export var foot: Texture2D
@export var girth := 1.0
## floor over the water
@export var stands := 128.0
@export var hips := 70.0
## nothing crosses its front
@export var legs_behind := false
## px the feet stand outside of the hips
@export var spread := 0.0
## from the front legs to the rear ones
@export var depth := 100.0
@export var upper := 72.0
@export var lower := 80.0
## where the knees go: outwards, up, behind
@export var knee := Vector3(1.0, 0.35, -0.3)


func half() -> float:
	return (deck.y - deck.x) * 0.5


func top() -> float:
	return stands + ridge
