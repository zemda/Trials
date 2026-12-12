class_name RunEnv
extends RefCounted


static func is_offline() -> bool:
	return OS.has_environment("TRIALS_OFFLINE")
