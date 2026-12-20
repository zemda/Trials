class_name AbilityDef
extends Resource

@export var id: StringName
@export var title: String
@export var icon: Texture2D
## shown instead of the icon while the ability has no charge
@export var spent_icon: Texture2D
## input action, empty when the ability reuses another one
@export var action: StringName
@export var default_events: Array[InputEvent] = []
## %s is replaced by the key of the action
@export var hint: String
