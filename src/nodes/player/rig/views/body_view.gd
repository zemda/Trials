class_name BodyView
extends Resource
## Where the parts of a figure sit on its grid seen from one side, so the same body can face us or turn side-on.

@export var torso: Texture2D
## cells the torso and the head move from where the body puts them
@export var torso_at := Vector2i.ZERO
@export var head_at := Vector2i.ZERO
## in head cells, near eye last
@export var eyes: Array[Vector2i] = []
## where the limbs join, in body cells, near side first
@export var shoulders: Array[Vector2i] = []
@export var hips: Array[Vector2i] = []
## furthest a free hand is drawn from its shoulder
@export var arm_reach := Vector2i(2, 2)
@export var foot_at := Vector2i(-2, -1)
## each arm keeps to its own side, off for a figure whose arms swing past its chest
@export var arms_apart := true
