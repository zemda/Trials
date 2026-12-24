class_name TimeFormat
extends RefCounted


static func clock(time_seconds: float) -> String:
	var minutes := floori(time_seconds / 60.0)
	var seconds := floori(fmod(time_seconds, 60.0))
	var hundredths := floori(fmod(time_seconds * 100.0, 100.0))
	return "%02d:%02d.%02d" % [minutes, seconds, hundredths]


static func minutes(time_seconds: float) -> String:
	if time_seconds <= 0.0:
		return "-:--"
	return "%d:%02d" % [floori(time_seconds / 60.0), floori(fmod(time_seconds, 60.0))]


static func best(time_seconds: float) -> String:
	return clock(time_seconds) if time_seconds > 0.0 else "--:--.--"
