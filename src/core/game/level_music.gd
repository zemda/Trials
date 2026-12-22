class_name LevelMusic
extends AudioStreamPlayer

const USUAL := preload("res://assets/effects_sounds/suno_level_looped.ogg")
## s it may be off the bar of the level
const OFF := 0.04
## s into a bar, when a level has begun to run smoothly
const BEGUN := 0.1
## s it would rather go back than skip the rest of a bar
const BACK := 0.25

var _share := 0.0
var _goes_on := false
var _led_by := 0
var _place := 0.0


func _init() -> void:
	bus = &"Music"


func play_for(scene: String) -> void:
	var level := LevelCatalog.find(scene)
	var track := level.music if level != null and level.music != null else USUAL
	if stream != track or not playing:
		stream = track
		_share = 0.0
		_goes_on = false
		var layers := stream as LayeredMusic
		if layers != null:
			layers.mix(_share)
		set_process(layers != null)
		play()


func _process(delta: float) -> void:
	var layers := stream as LayeredMusic
	if layers == null:
		return
	var lead := MusicLead.of(self)
	if lead != null:
		_goes_on = lead.second
		_follow(lead)
	else:
		_ask_law()
	var share := move_toward(_share, float(_goes_on), delta / (layers.rise if _goes_on else layers.fall))
	if share != _share:
		_share = share
		layers.mix(share)


func _ask_law() -> void:
	var law := WorldLaw.of(self)
	var flow := law.flow if law != null else 0
	# time going back leaves the music as it is
	if flow >= 0:
		_goes_on = flow > 0


# only where a bar begins, a slow machine would make it stutter
func _follow(lead: MusicLead) -> void:
	var place := lead.place()
	if lead.get_instance_id() != _led_by:
		_led_by = lead.get_instance_id()
		_place = 0.0
	if _place < BEGUN and place >= BEGUN:
		var ahead := fposmod(place - get_playback_position() - AudioServer.get_time_since_last_mix(), lead.bar)
		if ahead > lead.bar - BACK:
			ahead -= lead.bar
		if absf(ahead) > OFF:
			seek(fposmod(get_playback_position() + ahead, stream.get_length()))
	_place = place
