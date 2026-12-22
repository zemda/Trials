extends FSMState
## a gate has come down on it, it steps under it, bows and carries it for good

## px its shoulders are behind its feet
const SHOULDERS := 4.0
## px per s of that last step
const STEPS := 80.0


func update(delta: float) -> void:
	var figure := host as StoneFigure
	var way := -1.0 if figure.faces_left() else 1.0
	figure.position.x = move_toward(figure.position.x, figure.load_x - SHOULDERS * way, STEPS * delta)
	figure.top = move_toward(figure.top, StoneFigure.KNELT, (StoneFigure.HEIGHT - StoneFigure.KNELT) / figure.getting_up * delta)
	figure.pose(StoneFigure.Pose.RISES)
