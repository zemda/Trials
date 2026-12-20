class_name AudioPanel
extends SettingsPanel

const BUSES := {
	"Master": "Audio/MasterSlider",
	"Music": "Audio/MusicSlider",
	"SFX": "Audio/SFXSlider",
}


func _ready() -> void:
	apply_saved()
	show_saved()


func apply_saved() -> void:
	for bus: String in BUSES:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus), linear_to_db(GameOptions.volume(bus)))


func show_saved() -> void:
	for bus: String in BUSES:
		get_node(BUSES[bus]).value = GameOptions.volume(bus) * 100.0
	apply_saved()


func save() -> void:
	for bus: String in BUSES:
		GameOptions.set_volume(bus, get_node(BUSES[bus]).value / 100.0)
	apply_saved()
