extends RefCounted

# Order is stable in the audio laboratory. The director chooses instruments
# independently and calls these same lookups when it schedules the performance.
const FAMILIES := {
	"percussion":["snare_centre","snare_edge","rim_click","rimshot","ghost_note","flam","drag","double_stroke","press_roll","buzz_roll","brush_sweep","accented_snare","bass_drum","woodblock","cowbell","tambourine"],
	"cymbals":["cymbal_tap","ride_bell","hat_closed","hat_open","cymbal_swell","crash_short","crash_large","choke"],
	"trumpet":["muted_trumpet","trumpet_three","trumpet_fanfare","trumpet_high","brass_shake","trumpet_growl","trumpet_scoop","trumpet_hold","trumpet_cadence","cornet_call"],
	"saxophone":["sax_chromatic","sax_blues","sax_arpeggio","sax_swing","sax_gliss","sax_vibrato","sax_interlock","sax_streak","bari_answer"],
	"clarinet":["clarinet_turn","clarinet_run","clarinet_trill","clarinet_grace","clarinet_high","clarinet_reply","clarinet_fall"],
	"trombone":["trombone_stab","slide_up","slide_down","bone_growl","bone_bass"],
	"rhythm":["upright_bass","bass_walk","bass_slap","tuba_punch","piano_chop","ragtime_turn","banjo_strum"]
}
const PRESET_SAMPLES := {
	"wah_cornet_reply":["trumpet","Wah-muted cornet",0.542],
	"tuba_sustain":["rhythm","Tuba",0.061],
	"tenor_banjo_chop":["rhythm","Tenor banjo",0.023],
	"bass_sax_note":["saxophone","Bass saxophone",0.022],
	"bass_sax_rise":["saxophone","Bass saxophone",0.382],
	"cornet_open":["trumpet","Cornet",0.022],
	"cornet_run":["trumpet","Cornet",0.542],
	"cornet_lyric":["trumpet","Cornet",0.682],
	"cornet_mute":["trumpet","Muted cornet",0.022],
	"soprano_run":["saxophone","Soprano saxophone",0.432],
	"soprano_turn":["saxophone","Soprano saxophone",0.022],
}
const NOTE_VOICES := {
	"open_note":["trumpet","Trumpet"], "brass_shout_note":["trumpet","Trumpet"],
	"cornet_note":["trumpet","Cornet"], "muted_cornet_note":["trumpet","Muted cornet"],
	"wah_cornet_note":["trumpet","Wah-muted cornet"],
	"clarinet_note":["clarinet","Clarinet"], "soprano_note":["saxophone","Soprano saxophone"],
	"alto_note":["saxophone","Alto saxophone"], "tenor_note":["saxophone","Tenor saxophone"],
	"baritone_note":["saxophone","Baritone saxophone"], "bass_sax_note_live":["saxophone","Bass saxophone"],
	"trombone_note":["trombone","Trombone"], "trombone_fall_note":["trombone","Trombone"],
	"piano_note":["rhythm","Acoustic piano"], "bass_note":["rhythm","Upright bass"],
	"banjo_note":["rhythm","Banjo"], "tuba_note":["rhythm","Tuba"],
}
static var notes: Dictionary
static var gates := {}
const NOTE_BANK := "res://assets/audio/pit/ensemble_notes.res"

static var preset_streams := {}
static var articulations: Dictionary = {}

static func prepare() -> void:
	if not articulations.is_empty(): return
	var bank: Resource = load("res://assets/audio/pit/gameplay.res")
	if bank:
		articulations = bank.get_meta("articulations")

static func warm_notes() -> void:
	if notes.is_empty() and ResourceLoader.load_threaded_get_status(NOTE_BANK) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		ResourceLoader.load_threaded_request(NOTE_BANK)

static func take(id: String, intensity: float, round_robin: int) -> Dictionary:
	if PRESET_SAMPLES.has(id):
		if not preset_streams.has(id):
			preset_streams[id] = load("res://assets/audio/pit/presets/" + id + ".wav")
		return {"stream":preset_streams[id],"attack":PRESET_SAMPLES[id][2]}
	prepare()
	if not articulations.has(id):
		push_error("Unknown acoustic scoring articulation " + id)
		return {}
	var dynamics: Array = articulations[id]
	var alternates: Array = dynamics[roundi(clampf(intensity,0.0,1.0)*(dynamics.size()-1))]
	return alternates[posmod(round_robin,alternates.size())]

static func sample(id: String, intensity := .5, round_robin := 0) -> AudioStreamWAV:
	return take(id,intensity,round_robin).get("stream")

static func attack_seconds(id: String, intensity := .5, round_robin := 0) -> float:
	return take(id,intensity,round_robin).get("attack",0.0)

static func instrument_for(id: String) -> String:
	if NOTE_VOICES.has(id): return NOTE_VOICES[id][1]
	if PRESET_SAMPLES.has(id): return PRESET_SAMPLES[id][1]
	match id:
		"bass_drum": return "Bass drum"
		"woodblock": return "Woodblock"
		"cowbell": return "Cowbell"
		"tambourine": return "Tambourine"
		"hat_closed","hat_open": return "Hi-hat"
		"ride_bell","cymbal_tap": return "Ride cymbal"
		"cymbal_swell": return "Suspended cymbal"
		"cornet_call": return "Cornet part (trumpet)"
		"sax_chromatic","sax_arpeggio","sax_streak": return "Alto saxophone"
		"bari_answer": return "Baritone saxophone"
		"tuba_punch": return "Tuba"
		"piano_chop","ragtime_turn": return "Acoustic piano"
		"banjo_strum": return "Banjo"
	if id in FAMILIES.percussion: return "Snare"
	if id in FAMILIES.cymbals: return "Crash cymbal"
	if id in FAMILIES.trumpet: return "Trumpet"
	if id in FAMILIES.saxophone: return "Tenor saxophone"
	if id in FAMILIES.clarinet: return "Clarinet"
	if id in FAMILIES.trombone: return "Trombone"
	if id in FAMILIES.rhythm: return "Upright bass"
	return ""

# Choose pitch and velocity independently. Short notes damp the existing take
# without speeding it up, preserving the player's breath and tonguing.
static func note(id: String, midi: int, duration: float, strong: bool, alternate: int) -> Dictionary:
	if notes.is_empty():
		var status := ResourceLoader.load_threaded_get_status(NOTE_BANK)
		var warming := status in [ResourceLoader.THREAD_LOAD_IN_PROGRESS,ResourceLoader.THREAD_LOAD_LOADED]
		var bank: Resource = ResourceLoader.load_threaded_get(NOTE_BANK) if warming else load(NOTE_BANK)
		notes = bank.get_meta("articulations")
	var nearest: Array = []
	var distance := 128
	for group: Array in notes[id]:
		var gap := absi(midi-int(group[0].root))
		if gap < distance:
			distance = gap
			nearest = group
	var layer := (2 if strong else 0)
	var options := nearest.filter(func(take): return int(take.dynamic) == layer)
	if options.is_empty(): options = nearest
	var viable := options.filter(func(take):
		return take.stream.get_length()/pow(2.0,(midi-float(take.root))/12.0) >= duration*.89)
	if not viable.is_empty(): options = viable
	var take: Dictionary = options[posmod(alternate,options.size())]
	var pitch := pow(2.0,(midi-float(take.root))/12.0)
	var attack: float = take.attack
	var stream: AudioStreamWAV = take.stream
	var natural := stream.get_length()
	var end := minf(natural, snappedf(duration*pitch + attack, .012))
	if end < natural-.009:
		var cache_key := Vector2i(stream.get_instance_id(), roundi(end*1000))
		if not gates.has(cache_key):
			var frames := clampi(roundi(end*stream.mix_rate),1,stream.data.size()/4)
			var finish := frames * 4
			var pcm := stream.data.slice(0,finish)
			var fade := mini(frames,roundi(.022*stream.mix_rate))
			for i in range(frames-fade,frames):
				var gain := smoothstep(0.0,1.0,float(frames-1-i)/maxi(1,fade))
				pcm.encode_s16(i*4,roundi(pcm.decode_s16(i*4)*gain))
				pcm.encode_s16(i*4+2,roundi(pcm.decode_s16(i*4+2)*gain))
			var gated := AudioStreamWAV.new()
			gated.data = pcm
			gated.format = stream.format
			gated.mix_rate = stream.mix_rate
			gated.stereo = true
			if gates.size() >= 192: gates.erase(gates.keys()[0])
			gates[cache_key] = gated
		stream = gates[cache_key]
	return {"stream":stream,"pitch":pitch,"attack":attack}
