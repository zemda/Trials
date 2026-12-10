class_name RunEnv
extends RefCounted
## Switches for automated runs (headless tests, screenshot captures).
##
## Start the game with the environment variable TRIALS_OFFLINE=1 to keep it away
## from the Talo backend: no login, no analytics events, no leaderboard entries.
## Pair it with XDG_DATA_HOME pointing at a throwaway folder so user:// (saved
## times, settings, Talo credentials) is not the player's real one.


static func is_offline() -> bool:
	return OS.has_environment("TRIALS_OFFLINE")
