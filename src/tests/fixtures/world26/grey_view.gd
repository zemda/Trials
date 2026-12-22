extends CameraRest
## the view of a stage house

@export var zoom := 0.6


func _ready() -> void:
	super()
	GameManager.get_player().camera.zoom = Vector2.ONE * zoom
