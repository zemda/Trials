class_name AnchorRule
extends PropRule
## Ropes, chains and planks that hang from nothing but their own holder get an arm on a mast that stands on the ground.

## how far down the ground may be, in px
@export var max_drop := 960.0
## px from the holder to the mast
@export var arm := 56.0


func place(context: DepthContext, into: PropLayer) -> void:
	# a mount needs a tick to find out what it hangs from
	var tree := into.get_tree()
	for tick in 2:
		await tree.physics_frame
	if not is_instance_valid(into):
		return
	for mount: ChainMount in context.level.find_children("*", "ChainMount", true, false):
		if not await into.pacer.pace():
			return
		var top := mount.holder_top()
		if top.is_finite() and allowed(context, top):
			_carry(context, into, top)


func _carry(context: DepthContext, into: PropLayer, top: Vector2) -> void:
	var cell := context.grid.cell_at(top)
	var side := -1.0 if _hash(cell) < 0.5 else 1.0
	for turn: float in [side, -side]:
		var foot := top + Vector2(arm * turn, 0.0)
		var ground := context.grid.floor_under(foot, max_drop)
		if context.grid.is_solid(context.grid.cell_at(foot)) or not is_finite(ground):
			continue
		var mast := into.spawn(scene, foot)
		mast.set("side", turn)
		mast.set("length", ground - foot.y)
		return
