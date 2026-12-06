extends AudioStreamPlayer

# Use the painting actually on screen. A private room can have very different
# acoustics from the public venue that contains it.
const Evening = preload("res://scripts/boiler_evening.gd")
const WINDOW_ROOMS := [
	"apartment", "asylum_suite_panelled", "asylum_vacant", "asylum_private", "sail_loft",
	"venue_carriage", "venue_lock-in", "venue_penthouse", "venue_salon",
	"annex_carriage", "annex_lock-in", "annex_penthouse", "annex_salon",
	"private_1", "private_2", "private_3", "private_4", "private_5", "private_6",
	"light", "press", "tide_clock"
]
const OPEN_AIR := ["oil_quay", "whaling", "hotel", "asylum_street"]
const WINDOW := preload("res://assets/audio/foley/window_rain.wav")
const ROOF := preload("res://assets/audio/foley/rain_on_tin.wav")
const STREET := preload("res://assets/audio/foley/rain_outside.wav")

var interval := Timer.new()
var gap := 0.0

func _ready() -> void:
	bus = FrontSettings.WEATHER_BUS
	interval.one_shot = true
	add_child(interval)
	interval.timeout.connect(play)
	finished.connect(func(): interval.start(gap))

func quiet() -> void:
	interval.stop()
	stop()
	stream = null

func mix(room: String, night: int, effects_db: float, enabled: bool) -> void:
	if not enabled or not Evening.wet_night(night) or (room not in WINDOW_ROOMS and room not in OPEN_AIR):
		if stream != null: quiet()
		return
	var heavy := night % 4 == 2
	var outside := room in OPEN_AIR
	var sample := STREET if outside else ROOF if heavy and room == "apartment" else WINDOW
	volume_db = effects_db + (-14 if outside else -17 if heavy else -19)
	gap = 5.5 if heavy else 12.5
	if stream != sample:
		interval.stop()
		stream = sample
		play()
