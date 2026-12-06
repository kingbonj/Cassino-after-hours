extends RefCounted

const JazzPresets = preload("res://scripts/jazz_presets.gd")
var jazz_preset := 0
var jazz_swing := 0.0
var jazz_gate := 1.0
var jazz_bass := 0
var jazz_scale := 0
var jazz_attack := 0

const Acoustics = preload("res://scripts/acoustic_score_bank.gd")
const ACOUSTIC_LIMITS := {"ScorePercussion":10,"ScoreCymbals":7,"ScoreTrumpet":3,"ScoreSaxes":3,"ScoreClarinet":3,"ScoreTrombone":3,"ScoreRhythm":6}
const BUSES := {"percussion":"ScorePercussion","cymbals":"ScoreCymbals","trumpet":"ScoreTrumpet",
	"saxophone":"ScoreSaxes","clarinet":"ScoreClarinet","trombone":"ScoreTrombone","rhythm":"ScoreRhythm"}
const HORNS := ["ScoreTrumpet","ScoreSaxes","ScoreClarinet","ScoreTrombone"]

# The ceiling and override belong to the rehearsal controls. In a match the
# terminal figure follows the actual take and the gestures that built it.
var tempo_bpm := 0.0
var fanfare_limit := 5
var fanfare_override := 0
var ensemble_intensity := 1.0
var fanfare_tier := 0
var duck: Callable
var muted_instruments := {}
var last_phrase := {}
var foreground_end := -2.0
var first_melodic_at := INF
var unanswered_call := ""
var fallback_key := 0
var uncertain_key := false

signal audio_event(event: Dictionary,id: String,scheduled: float,dispatched: float,estimated_attack: float)
var output: Callable
var seek_output: Callable
var harmony: Callable
var hush: Callable
var layering := true
var rng := RandomNumberGenerator.new()
var sheet: Array[Dictionary] = []
var sheet_cursor := 0
var takes := {}
var current_timeline: RefCounted
var cancelled := false
var first_dispatch := 0.0

func reset_performance() -> void:
	finish_performance()
	sheet.clear()
	sheet_cursor = 0
	current_timeline = null
	cancelled = false
	first_dispatch = 0.0

func stop_performance() -> void:
	if cancelled: return
	cancelled = true
	sheet.clear()
	if hush.is_valid(): hush.call()
	finish_performance()

func instrument_bus(id: String) -> String:
	if Acoustics.NOTE_VOICES.has(id): return BUSES[Acoustics.NOTE_VOICES[id][0]]
	if Acoustics.PRESET_SAMPLES.has(id): return BUSES[Acoustics.PRESET_SAMPLES[id][0]]
	for family in Acoustics.FAMILIES:
		if id in Acoustics.FAMILIES[family]: return BUSES[family]
	return "ScorePercussion"

func stroke(event: Dictionary, id: String, db: float, at: float, swell_window := 0.0, interval := 0) -> void:
	var bus := instrument_bus(id)
	if muted_instruments.get(id,false) or muted_instruments.get(bus,false): return
	var variant: int = takes.get(id,0)
	takes[id] = variant+1
	var energy := clampf((.12+.60*float(event.intensity)+.28*float(event.significance))*ensemble_intensity,0,1)
	var stream := Acoustics.sample(id,energy,variant)
	if not stream: return
	var pitch := rng.randf_range(.984,1.016)
	if bus in HORNS or bus == "ScoreRhythm":
		var key := int(harmony.call(at)) if harmony.is_valid() else 0
		if key < 0:
			key = fallback_key
			uncertain_key = true
		else:
			fallback_key = key
		pitch = pow(2.0,(posmod(key+6,12)-6+interval)/12.0)
	var attack := Acoustics.attack_seconds(id,energy,variant)
	var offset := 0.0
	if swell_window > 0:
		pitch = clampf(attack/maxf(.12,swell_window),.83,1.30)
		if seek_output.is_valid(): offset = maxf(0,attack-swell_window*pitch)
	var lead := maxf(0,(attack-offset)/pitch)
	sheet.append({"at":at,"start":at-lead,"lead":lead,"id":id,"bus":bus,"stream":stream,
		"pitch":pitch,"gain":db,"offset":offset,"event":event})
	if bus in HORNS or bus == "ScoreRhythm": first_melodic_at = minf(first_melodic_at,at-lead)

func jazz_note(event: Dictionary, id: String, midi: int, duration: float, db: float, at: float, strong: bool, technique: String, beat: float) -> void:
	var bus := instrument_bus(id)
	if muted_instruments.get(id,false) or muted_instruments.get(bus,false): return
	var variant: int = takes.get(id,0)
	takes[id] = variant+1
	var gate := clampf(duration*jazz_gate,.035,.75)
	var take := Acoustics.note(id,midi,gate,strong,variant)
	var pitch: float = take.pitch
	var lead: float = take.attack/pitch
	var cue := event.duplicate()
	cue.merge({"midi":midi,"gate":gate,"sounded":take.stream.get_length()/pitch,"beat":beat,"technique":technique})
	sheet.append({"at":at,"start":at-lead,"lead":lead,"id":id,"bus":bus,"stream":take.stream,
		"pitch":pitch,"gain":db,"offset":0.0,"event":cue})
	first_melodic_at = minf(first_melodic_at,at-lead)

func prepare_performance(timeline: RefCounted) -> void:
	if cancelled or current_timeline == timeline: return
	current_timeline = timeline
	sheet.clear()
	sheet_cursor = 0
	foreground_end = -2.0
	first_melodic_at = INF
	unanswered_call = ""
	uncertain_key = false
	fallback_key = 0
	fanfare_tier = choose_tier(timeline)
	var quarter := 60.0/clampf(tempo_bpm,70,200) if tempo_bpm > 0 else .48
	if jazz_preset > 0:
		JazzPresets.arrange(jazz_preset,self,timeline,quarter)
	else:
		var last_rhythm := -2.0
		var last_roll := -2.0
		var last_crash := -2.0
		var last_credit := -2.0
		var last_accent := -2.0
		var odd := false
		var lead_index := 0
		for e: Dictionary in timeline.events:
			var t: float = e.at
			var g := clampf(float(e.intensity)*ensemble_intensity,0,1)
			var local: float = e.local
			var significance: float = e.significance
			var weight := -10.0+3*g
			match e.kind:
				"card":
					odd = not odd
					var articulation := "woodblock" if e.power == 0 and not odd else "rim_click"
					if e.power == 0 and g > .4: articulation = "snare_edge" if odd else "double_stroke"
					if e.power >= 2 or e.build: articulation = "snare_edge"
					if e.special: articulation = "cowbell"
					if e.retrigger: articulation = "double_stroke"
					stroke(e,articulation,weight,t)
					if layering and e.special: stroke(e,"hat_closed",-16,t)
					if layering and e.multiply:
						var call := "trumpet_three" if e.power >= 2 else "muted_trumpet"
						if phrase(e,call,-7,t): unanswered_call = "reed"
				"source":
					if e.label in ["Sweep","Four of a kind","Build combination"]:
						stroke(e,"rimshot",-6,t)
						if layering and e.label == "Four of a kind": stroke(e,"tambourine",-16,t)
						last_accent = t
					elif significance > .65 and e.label != "Card":
						stroke(e,"flam",-8,t)
						last_accent = t
					if layering and fanfare_tier > 0 and e.label != "Card" and (significance >= .52 or e.label in ["Sweep","Build combination","Four of a kind"]):
						var id := select_phrase("early_call",["muted_trumpet","cornet_call","trumpet_scoop"]) if g < .65 else select_phrase("hot_call",["trumpet_growl","cornet_call","bari_answer","bone_growl"])
						if phrase(e,id,-8,t): unanswered_call = "reed"
					if layering and e.label != "Card" and t-last_rhythm > 1.33*quarter and g > .22 and t < timeline.finish-.48:
						var id := select_phrase("comp",["banjo_strum","bass_slap","upright_bass","piano_chop","tuba_punch"])
						stroke(e,id,-12,t)
						last_rhythm = t
				"credit":
					var gap := t-last_credit
					last_credit = t
					var dense := gap < .12 or g > .65 or local > .70
					# A roll spans successive notches, punctuated by accents on real receipts.
					if dense and t-last_roll > lerpf(.40,.24,g):
						var roll := "brush_sweep" if g < .25 else "press_roll" if local < .8 else "buzz_roll"
						stroke(e,roll,-17+5*g+3*local,t)
						last_roll = t
					elif t-last_roll > .27 and t-last_accent > .09:
						odd = not odd
						stroke(e,"ghost_note" if odd else "snare_centre",-16+3*g,t)
					if layering and local < .30 and g < .3 and gap > .15 and e.contribution >= 6:
						stroke(e,"cymbal_tap",-21,t)
					if layering and t-last_accent > .19 and e.contribution >= 8:
						stroke(e,"hat_closed" if local < .65 else "ride_bell",-18+3*g,t)
						last_accent = t
					# The answering player waits for the caller's phrase to finish,
					# then lands on a later paid notch. No independent beat clock.
					if layering and fanfare_tier >= 2 and t > foreground_end+quarter/6.0 and t < timeline.finish-.95:
						if unanswered_call == "reed" and local > .24:
							var id := select_phrase("reed_response",["sax_blues","sax_chromatic","clarinet_reply","sax_swing"]) if fanfare_tier > 2 else select_phrase("short_reply",["clarinet_grace","sax_gliss","bari_answer"])
							if phrase(e,id,-7,t): unanswered_call = "bone" if g > .52 else ""
						elif unanswered_call == "bone" and local > .52:
							if phrase(e,select_phrase("low_answer",["slide_down","slide_up","trombone_stab","bone_growl"]),-9,t): unanswered_call = ""
						elif g > .67 and local >= .73 and lead_index%2 == 0:
							if phrase(e,select_phrase("reed_pickup",["clarinet_high","sax_arpeggio","clarinet_run","sax_streak"]),-7,t):
								lead_index += 1
					if layering and t-last_rhythm > 2*quarter and g > .32 and t < timeline.finish-.55:
						var id := "bass_walk" if g < .73 else select_phrase("stride",["bass_walk","ragtime_turn","banjo_strum"])
						stroke(e,id,-11,t)
						last_rhythm = t
				"threshold":
					var gap := t-maxf(0,last_crash)
					var approach := minf(lerpf(.34,.80,g),gap*.74)
					if layering and approach >= .16:
						stroke(e,"cymbal_swell",-16+4*g,t,approach)
					var cymbal := "choke" if gap < .47 else "crash_large" if g > .72 and gap > .85 else "crash_short"
					stroke(e,cymbal,-9+2*g-(2 if gap < .7 else 0),t)
					if layering:
						stroke(e,"bass_drum",-9+2*g,t)
						if fanfare_tier >= 2 and t < timeline.finish-.62:
							var id: String
							if g < .40: id = "muted_trumpet"
							elif e.threshold%3 == 1: id = select_phrase("brass_call",["trumpet_three","cornet_call","trumpet_scoop"])
							elif e.threshold%3 == 2: id = select_phrase("reed_lead",["clarinet_trill","clarinet_turn","sax_swing","clarinet_fall","sax_vibrato"])
							else: id = select_phrase("rising_lead",["sax_interlock","trumpet_high","brass_shake","trumpet_hold"])
							if phrase(e,id,-6,t):
								unanswered_call = "reed" if instrument_bus(id)=="ScoreTrumpet" else "bone"
								lead_index += 1
					last_crash = t
				"multiplier":
					if e.notch == 1:
						stroke(e,"drag",-12,t)
						if layering and fanfare_tier > 1 and t > foreground_end and timeline.finish-t > .25:
							phrase(e,"muted_trumpet",-9,t)
					elif e.notch == 4 and g > .45:
						stroke(e,"hat_open",-16,t)
				"climax":
					if layering and e.occult and not timeline.reduced:
						phrase(e,"bone_growl",-12,t)
				"resolve":
					if timeline.reduced:
						stroke(e,"brush_sweep" if e.threshold == 0 else "bass_drum",-10,t)
					elif fanfare_tier == 0:
						stroke(e,"rim_click",-12,t)
					else:
						stroke(e,"flam" if fanfare_tier < 4 else "bass_drum",-7,t)
						if layering: finish_chorus(e,t)
	sheet.sort_custom(func(a,b): return a.start < b.start)
	reserve_accents()
	first_dispatch = sheet[0].start if not sheet.is_empty() else 0.0

func choose_tier(timeline: RefCounted) -> int:
	if fanfare_override > 0: return clampi(fanfare_override,1,5)
	if timeline.reduced: return 0
	var mult: float = timeline.multiplier
	var share: float = timeline.points/maxf(1,timeline.goal)
	var laps: int = timeline.final_laps
	var broad := false
	var big_source := false
	for e: Dictionary in timeline.events:
		broad = broad or e.get("label","") in ["Four of a kind","Sweep","Build combination"]
		big_source = big_source or int(e.get("source_value",0)) >= 40
	var tier := 0
	if laps > 0 or big_source or mult >= 1.5: tier = 1
	if laps >= 2 or mult >= 2 or (big_source and share >= .50): tier = 2
	if (laps >= 3 and broad) or (mult >= 3 and laps > 0): tier = 3
	if laps >= 4 and broad and (share >= 1 or mult >= 2.5): tier = 4
	if laps >= 6 and broad and share >= 2.3 and mult >= 2: tier = 5
	return clampi(roundi(tier*ensemble_intensity),0,mini(5,fanfare_limit))

func select_phrase(role: String, ids: Array) -> String:
	var options := ids.duplicate()
	if options.size() > 1: options.erase(last_phrase.get(role,""))
	var selected: String = options[rng.randi_range(0,options.size()-1)]
	last_phrase[role] = selected
	return selected

# Principal attack is tied to the receipt. Protect the previous solo's body
# while allowing two players' natural room tails to touch.
func phrase(e: Dictionary, id: String, gain: float, target: float) -> bool:
	var count := sheet.size()
	stroke(e,id,gain,target)
	if count == sheet.size(): return false
	var n: Dictionary = sheet.back()
	if n.start < foreground_end:
		sheet.pop_back()
		return false
	foreground_end = n.start + n.stream.get_length()/n.pitch*.80
	return true

func finish_chorus(e: Dictionary,t: float) -> void:
	var first := sheet.size()
	match fanfare_tier:
		1: stroke(e,select_phrase("punctuation",["muted_trumpet","cornet_call","trombone_stab"]),-7,t)
		2: stroke(e,select_phrase("flourish",["trumpet_three","clarinet_run","trumpet_scoop"]),-6,t)
		3:
			stroke(e,"trumpet_three",-6,t)
			stroke(e,"sax_vibrato",-10,t)
			stroke(e,"bass_slap",-10,t)
		4,5:
			stroke(e,"trumpet_fanfare" if fanfare_tier==4 else "trumpet_cadence",-5,t)
			stroke(e,"bone_bass",-9,t)
			stroke(e,"crash_short",-11,t)
			stroke(e,"tuba_punch" if fanfare_tier==4 else "bass_slap",-9,t)
			if fanfare_tier == 5:
				stroke(e,"sax_streak",-9,t)
				stroke(e,"piano_chop",-12,t)

	# Give the final lead its own space. A terminal run's beginning may
	# precede its annotated downbeat by several scoring contributions.
	if first == sheet.size(): return
	var start := t
	for i in range(first,sheet.size()):
		if sheet[i].bus in HORNS: start = minf(start,sheet[i].start)
	for i in range(first-1,-1,-1):
		var n := sheet[i]
		if n.bus in HORNS and n.start+n.stream.get_length()/n.pitch*.77 > start:
			sheet.remove_at(i)

func finish_performance() -> void:
	if duck.is_valid(): duck.call(0.0)

# Reserve space for every threshold cymbal and its anticipating swell, even
# when several live ride/hat tails overlap. Include the device lookahead padding.
func reserve_accents() -> void:
	var tails := {}
	var accepted: Array[Dictionary] = []
	for note in sheet:
		var bus: String = note.bus
		var endings: Array = tails.get(bus,[])
		for i in range(endings.size()-1,-1,-1):
			if endings[i] < note.start-.14: endings.remove_at(i)
		var critical: bool = note.event.kind in ["resolve","threshold","multiplier"]
		var reserve := 2 if bus == "ScoreCymbals" else 1
		if not critical and endings.size() >= int(ACOUSTIC_LIMITS[bus])-(0 if note.event.kind == "ensemble" else reserve): continue
		if bus == "ScoreCymbals":
			note.gain -= minf(3.5,endings.size()*.85)
		endings.append(note.start+(note.stream.get_length()-note.offset)/note.pitch)
		tails[bus] = endings
		accepted.append(note)
	sheet = accepted

func perform(timeline: RefCounted, elapsed: float, latency: float) -> void:
	if cancelled: return
	prepare_performance(timeline)
	if duck.is_valid() and first_melodic_at < INF:
		var entry := smoothstep(first_melodic_at-.28,first_melodic_at+.20,elapsed)
		var global: float = timeline.snapshot(elapsed).global
		var release := 1.0-smoothstep(timeline.finish+.08,timeline.finish+.65,elapsed)
		var depth := minf(11.0,1.5+fanfare_tier*1.15+global*2.6+(1.8 if uncertain_key else 0.0))
		duck.call(-depth*entry*release)
	var speaker_time := elapsed+maxf(0,latency)
	# The next mixer block may be 93 ms on Godot's dummy driver. Queue a
	# whole block ahead, then position the transient inside it in PCM frames.
	var block := .0 if not Engine.get_write_movie_path().is_empty() else clampf(AudioServer.get_time_since_last_mix()+AudioServer.get_time_to_next_mix(),.004,.12)
	var lookahead := block+.025
	while sheet_cursor < sheet.size() and sheet[sheet_cursor].start <= speaker_time+lookahead:
		var note := sheet[sheet_cursor]
		sheet_cursor += 1
		# If a stalled frame would replay a backlog, drop stale accompaniment.
		# A recent significant accent can still accompany its visible catch-up.
		if speaker_time-note.start > (.20 if note.event.kind in ["threshold","resolve"] else .09): continue
		var padding := maxf(0,note.start-speaker_time)
		var played: AudioStreamWAV = note.stream
		var offset: float = note.offset
		if padding > .0001:
			played = padded_take(played,offset,padding*note.pitch)
			offset = 0.0
		played.set_meta("score_articulation",note.id)
		if seek_output.is_valid():
			seek_output.call(played,note.gain,note.pitch,note.bus,offset)
		elif output.is_valid():
			output.call(played,note.gain,note.pitch,note.bus)
		audio_event.emit(note.event,note.id,note.at,elapsed,speaker_time+padding+note.lead)

static func padded_take(source: AudioStreamWAV, offset: float, silence: float) -> AudioStreamWAV:
	var bytes_per_frame := 4 if source.stereo else 2
	var prefix := PackedByteArray()
	prefix.resize(roundi(silence*source.mix_rate)*bytes_per_frame)
	if offset > 0:
		prefix.append_array(source.data.slice(roundi(offset*source.mix_rate)*bytes_per_frame))
	else:
		prefix.append_array(source.data)
	var copy := AudioStreamWAV.new()
	copy.stereo = source.stereo
	copy.format = source.format
	copy.mix_rate = source.mix_rate
	copy.data = prefix
	return copy
