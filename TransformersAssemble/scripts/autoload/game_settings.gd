extends Node

## Global game settings and faction theme.
## Faction is cosmetic only and can be changed at any time.

signal faction_changed(faction: String)
signal settings_changed()

enum Faction { AUTOBOTS, DECEPTICONS }

var current_faction: Faction = Faction.AUTOBOTS

# Audio settings (0.0 - 1.0)
var master_volume: float = 1.0
var music_volume: float = 0.8
var sfx_volume: float = 0.8

# Video settings
var fullscreen: bool = false
var vsync: bool = true
var resolution_index: int = 1

const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]

const FACTION_NAMES := {
	Faction.AUTOBOTS: "Autobots",
	Faction.DECEPTICONS: "Decepticons",
}

# Autobot palette: red / blue / silver
const AUTOBOT_THEME := {
	"primary": Color("#C62828"),
	"primary_hover": Color("#E53935"),
	"secondary": Color("#1565C0"),
	"secondary_hover": Color("#1E88E5"),
	"accent": Color("#4FC3F7"),
	"panel": Color("#121826"),
	"panel_light": Color("#1C2638"),
	"text": Color("#F2F5F9"),
	"text_muted": Color("#AAB4C4"),
	"background_top": Color("#0A1020"),
	"background_bottom": Color("#1A0F14"),
	"metal": Color("#C9D1D9"),
}

# Decepticon palette: purple / metallic / dark
const DECEPTICON_THEME := {
	"primary": Color("#6A1B9A"),
	"primary_hover": Color("#8E24AA"),
	"secondary": Color("#4A5568"),
	"secondary_hover": Color("#718096"),
	"accent": Color("#B388FF"),
	"panel": Color("#16141C"),
	"panel_light": Color("#23202B"),
	"text": Color("#F3F0F7"),
	"text_muted": Color("#B8B0C6"),
	"background_top": Color("#0D0912"),
	"background_bottom": Color("#1A141F"),
	"metal": Color("#9AA3AD"),
}

func _ready() -> void:
	apply_video_settings()
	apply_audio_settings()

func get_theme_colors() -> Dictionary:
	if current_faction == Faction.AUTOBOTS:
		return AUTOBOT_THEME
	return DECEPTICON_THEME

func get_faction_name() -> String:
	return FACTION_NAMES[current_faction]

func set_faction(faction: Faction) -> void:
	if current_faction == faction:
		return
	current_faction = faction
	faction_changed.emit(get_faction_name())

func toggle_faction() -> void:
	if current_faction == Faction.AUTOBOTS:
		set_faction(Faction.DECEPTICONS)
	else:
		set_faction(Faction.AUTOBOTS)

func is_autobots() -> bool:
	return current_faction == Faction.AUTOBOTS

func apply_audio_settings() -> void:
	_set_bus_volume("Master", master_volume)
	_set_bus_volume("Music", music_volume)
	_set_bus_volume("SFX", sfx_volume)
	settings_changed.emit()

func _set_bus_volume(bus_name: String, linear: float) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		# Fallback: apply to Master if named bus doesn't exist.
		bus_index = AudioServer.get_bus_index("Master")
	if bus_index == -1:
		return
	var db := linear_to_db(clampf(linear, 0.0001, 1.0))
	if linear <= 0.001:
		db = -80.0
	AudioServer.set_bus_volume_db(bus_index, db)

func apply_video_settings() -> void:
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var res := RESOLUTIONS[clampi(resolution_index, 0, RESOLUTIONS.size() - 1)]
		DisplayServer.window_set_size(res)
	
	if vsync:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	else:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	settings_changed.emit()

func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	apply_audio_settings()

func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	apply_audio_settings()

func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	apply_audio_settings()

func set_fullscreen(value: bool) -> void:
	fullscreen = value
	apply_video_settings()

func set_vsync(value: bool) -> void:
	vsync = value
	apply_video_settings()

func set_resolution(index: int) -> void:
	resolution_index = clampi(index, 0, RESOLUTIONS.size() - 1)
	apply_video_settings()
