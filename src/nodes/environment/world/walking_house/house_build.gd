class_name HouseBuild
extends Resource

@export var body: Texture2D
@export var lights: Texture2D
@export var flank: Texture2D
## x in the picture between one window and the next
@export var between_windows := PackedFloat32Array()
## px of the world to one of the pictures
@export var px := 1.0
## middle of the floor in the picture
@export var floor_spot := Vector2(128.0, 128.0)
## from the floor up to what he runs on
@export var ridge := 112.0
## tops of them, x from the middle and y over the floor
@export var chimneys := PackedVector2Array()
## ends of the ridge, from the middle
@export var deck := Vector2(-96.0, 96.0)
@export var wall := 92.0
@export var eave := 56.0
@export_group("Far away")
## small pictures in a line: asleep, three of getting up, six steps
@export var far: Texture2D
@export var far_lights: Texture2D
@export_group("Legs")
@export var thigh: Texture2D
@export var shin: Texture2D
@export var foot: Texture2D
@export var girth := 1.0
## times as big as a house, its steps are as much higher and slower
@export var bulk := 1.0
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


# where its lights begin when only this share of the windows still burns
func lit_from(share: float) -> float:
	var out := between_windows.size() + 1 - ceili(share * (between_windows.size() + 1))
	if out == 0:
		return 0.0
	return between_windows[out - 1] if out <= between_windows.size() else float(lights.get_width())


func top() -> float:
	return stands + ridge
