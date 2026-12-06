class_name FrontSettings
extends RefCounted

const PATH = "user://settings.cfg"
const WEATHER_BUS := &"Weather"
const DEFAULTS = {"fullscreen": true, "resolution": 5, "master": 80,
	"music": 80, "effects": 85, "music_muted": false, "effects_muted": false, "motion": true, "vsync": true, "graphics": 0,
	"activity_guides": true, "reading_size": 0, "film_reading": 1, "jazz_preset": 0, "club_acoustics": true, "weather_sounds": true, "brisk_play": false, "table_comments": true, "show_ai_labels": false, "large_indices": false,
	"courts": 0, "builds": true, "sweeps": false, "final_sweep": true, "partners": false, "slot": 1,
	"quick_portrait": 0, "player_name": "You", "accent": 0, "ladder_slot": 1, "ladder_challenge": "", "player_cursors": {}}
const SIZES = [Vector2i(960, 600), Vector2i(1152, 720), Vector2i(1280, 720),
	Vector2i(1280, 960), Vector2i(1600, 900), Vector2i(1920, 1080),
	Vector2i(1920, 1200), Vector2i(1920, 1280), Vector2i(2256, 1504),
	Vector2i(2560, 1440), Vector2i(2560, 1600), Vector2i(2880, 1920),
	Vector2i(3840, 2160), Vector2i(3840, 2400), Vector2i(3840, 2560)]
const ACCENTS := [
	["Gold", Color("#f4b977")], ["Jade", Color("#a1ddcc")],
	["Rose", Color("#e7a0bc")], ["Periwinkle", Color("#a9baff")],
	["Copper", Color("#da9063")], ["Coral", Color("#ff8482")],
	["Marigold", Color("#f5d351")], ["Citron", Color("#d1de73")],
	["Fern", Color("#78bc80")], ["Turquoise", Color("#58cddd")],
	["Lilac", Color("#cb9deb")], ["Ivory", Color("#f3e5c9")],
]
var values := DEFAULTS.duplicate(true)
static var campaign_tips := true
static var reading_increment := 0

static func reading_size(base: int) -> int:
	return base + reading_increment

static func accent_colour(index: int) -> Color:
	return ACCENTS[clampi(index, 0, ACCENTS.size() - 1)][1]

func apply_reading() -> void:
	campaign_tips = values.activity_guides
	reading_increment = 2 * clampi(int(values.reading_size),0,2)

func _init() -> void:
	var config := ConfigFile.new()
	if config.load(PATH) == OK:
		for key in DEFAULTS:
			values[key] = config.get_value("preferences", key, DEFAULTS[key])
		values.player_cursors = values.player_cursors.duplicate(true) if values.player_cursors is Dictionary else {}
		if not config.has_section_key("preferences","film_reading") and not values.motion:
			values.film_reading = 0

	apply_reading()

func store() -> Error:
	apply_reading()
	var config := ConfigFile.new()
	for key in values:
		config.set_value("preferences", key, values[key])
	return config.save(PATH)

func house() -> Dictionary:
	return {"courts": values.courts, "builds": values.builds, "final_sweep": values.final_sweep, "partners": values.partners}

func apply_master() -> void:
	var volume := float(values.master) / 100
	AudioServer.set_bus_mute(0, volume <= 0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(.001, volume)))

func apply(window: Window) -> void:
	apply_master()
	apply_weather()
	apply_club_acoustics()
	apply_score_volume()
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	window.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values.vsync else DisplayServer.VSYNC_DISABLED)
	var mode := Window.MODE_FULLSCREEN if values.fullscreen else Window.MODE_WINDOWED
	if window.mode != mode:
		window.mode = mode
	if not values.fullscreen:
		var desired: Vector2i = SIZES[clampi(values.resolution, 0, SIZES.size() - 1)]
		var usable := DisplayServer.screen_get_usable_rect(window.current_screen)
		window.size = desired.min(usable.size)
		window.position = usable.position + (usable.size - window.size) / 2

func texture_filter() -> CanvasItem.TextureFilter:
	return CanvasItem.TEXTURE_FILTER_NEAREST if values.graphics == 0 else CanvasItem.TEXTURE_FILTER_LINEAR

func music_db() -> float:
	return linear_to_db(maxf(.001, float(values.music) / 100)) - 9

func effects_db() -> float:
	return linear_to_db(maxf(.001, float(values.effects) / 100))

# The fader follows the ensemble limiter, keeping the whole slider usable on
# loud hands. Muting the bus also silences the last drum and room-reflection tails.
func apply_score_volume() -> void:
	var bus := AudioServer.get_bus_index(&"Score")
	AudioServer.set_bus_volume_db(bus, effects_db())
	AudioServer.set_bus_mute(bus, values.effects_muted or values.effects <= 0)

func apply_weather() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(WEATHER_BUS), not values.weather_sounds)

# Keep the room return on the score bus so the music and weather retain their mixes.
func apply_club_acoustics() -> void:
	var bus := AudioServer.get_bus_index(&"Score")
	if bus < 0: return
	for i in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus,i).resource_name == "Gambling hall reflections":
			AudioServer.set_bus_effect_enabled(bus,i,values.club_acoustics)
			return
