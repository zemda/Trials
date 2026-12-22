extends CreatureReplayTrack


func is_rooted() -> bool:
	return not (target() as LurkingEnemy).can_stop_lurking
