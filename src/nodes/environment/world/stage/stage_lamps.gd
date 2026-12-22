class_name StageLamps
extends Node
## The lamps of the theatre: they show where to look, throw the shadows and jump at every blow.

const CHEST := Vector2(0.0, -20.0)

@export var stage: TakeStage
@export var limelight: Limelight
@export var footlights: Footlights
@export var dust: CPUParticles2D
@export var his_shadow: ShadowThrower


func _ready() -> void:
	await stage.ready
	var rig: PlayerRig = stage.player.get_node(^"Rig")
	his_shadow.source = func() -> RigPose: return rig.view.shown_pose() if stage.player.visible else null
	for puppet in stage.cast.puppets:
		puppet.figure.shadow.footlights = footlights
	stage.knocked.connect(_on_blow.bind(1.6, 2.2, 0.12).unbind(1))
	stage.curtain.landed.connect(_on_blow.bind(1.0, 4.0, 0.2))
	limelight.jump_to(stage.mark.global_position + CHEST)


func _process(_delta: float) -> void:
	his_shadow.global_position = stage.player.global_position
	limelight.is_lit = not stage.curtain.is_closed()
	limelight.aim = _worth_seeing() + CHEST


## where the light goes: his place, then the one who shows him, then himself
func _worth_seeing() -> Vector2:
	if stage.mark.is_asked_for:
		return stage.mark.global_position
	if stage.is_played:
		return stage.player.global_position
	return stage.cast.puppets[0].shown_at() if not stage.has_a_wish() else stage.mark.global_position


func _on_blow(flare: float, shake: float, seconds: float) -> void:
	footlights.flare(flare)
	dust.restart()
	stage.player.camera.shake(shake, seconds)
