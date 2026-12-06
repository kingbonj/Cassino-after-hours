extends RefCounted

const NAMES := ["Default — Cassino After Hours","Hot 5 & 7","King’s Court","Red Hot Peppers","Duke’s Table","The Bechet Effect","Bix Six","Rhythm Kings"]
const DESCRIPTIONS := [
	"The original Cloverleaf band. Trumpet, saxes, clarinet, trombone, rhythm section and drums.",
	"A climbing cornet call returns in different registers as the clarinet curls around it. Tuba and drums join after the first meter crossing.",
	"A muted call from one side of the floor and an open cornet answer from the other. Listen for the held note between the two horns.",
	"Left-hand piano, clipped ensemble hits and holes in the beat. A chromatic piano break takes over when the other players stop.",
	"Low baritone figures and closely voiced reeds set up a growling muted cornet. The section gathers behind the brass for the final hit.",
	"A single reed player carries the melody. Larger captures switch from clarinet to soprano, with held notes, fluttering turns and dry banjo offbeats.",
	"Unhurried cornet phrases lean across the beat, reaching for sixths and ninths. Bass sax and soft piano keep the pulse underneath.",
	"Clarinet, cornet and trombone pursue different lines at once. A two-beat bass and banjo hold the counterpoint together."
]
const SCALES := ["Written part","Major","Blues","Chromatic","Whole tone"]
const SCALE_NOTES := [[0],[0,2,4,5,7,9,11,12],[0,3,5,6,7,10,12],[0,1,2,3,4,5,6,7,8,9,10,11,12],[0,2,4,6,8,10,12]]

# One four-beat antecedent and one consequent per line. Entries are onset,
# concert MIDI note, gate in beats, then optional stronger articulation.
# An onset at x.5 is a swung eighth. The other fractions are written as played.
const BANDS := [
	{},
	{ "bpm":176.0, "swing":.64, "lead":"cornet_note", "bass":"tuba_note", "feel":"two",
		"a":[[0.5,67,.27],[1,72,.48],[1.5,76,.28],[2,79,.78,1],[3.5,76,.27]],
		"b":[[0.5,69,.28],[1,74,.42],[1.5,77,.28],[2,81,.46,1],[2.5,79,.24],[3,76,.46],[3.5,78,.29]],
		"answers":[["clarinet_note",[[1.5,81,.30],[2,82,.34],[2.5,79,.24],[3,76,.72]]],["trombone_note",[[0,48,.75],[2.5,55,.48],[3.5,58,.31]]]],
		"final":[["brass_shout_note",84,1.30],["clarinet_note",76,1.08],["trombone_note",55,.91]] },
	{ "bpm":148.0, "swing":.59, "lead":"wah_cornet_note", "bass":"bass_note", "feel":"two",
		"a":[[0,67,.51],[0.5,70,.32],[1,69,.81]],
		"b":[[0,65,.51],[0.5,68,.31],[1,67,.81],[2.5,70,.27]],
		"answers":[["cornet_note",[[1.5,72,.53],[2,75,.29],[2.5,74,.25],[3,72,.68]]],["clarinet_note",[[2,79,.47],[3.5,76,.23]]]],
		"final":[["muted_cornet_note",67,.72],["cornet_note",76,1.02],["clarinet_note",72,.95]] },
	{ "bpm":169.0, "swing":.56, "lead":"piano_note", "bass":"bass_note", "feel":"stop",
		"a":[[0,72,.33],[0.5,76,.27],[1,79,.42],[2.25,76,.18],[2.5,75,.18],[2.75,74,.18],[3,73,.19],[3.25,72,.34]],
		"b":[[0,77,.26],[0.5,81,.28],[1,84,.39],[2,80,.19],[2.25,79,.19],[2.5,77,.19],[2.75,76,.19],[3,75,.19],[3.5,71,.27]],
		"answers":[["open_note",[[0,72,.24],[1,79,.30]]],["clarinet_note",[[0,76,.24],[1,82,.30]]],["trombone_fall_note",[[0,55,.35],[1,58,.44]]]],
		"final":[["piano_note",72,.61],["open_note",79,.54],["trombone_fall_note",48,.63]] },
	{ "bpm":137.0, "swing":.67, "lead":"wah_cornet_note", "bass":"tuba_note", "feel":"jungle",
		"a":[[0.5,68,.42],[1,67,.78],[2.5,63,.58],[3.5,66,.34,1]],
		"b":[[0,67,.87],[1.5,70,.40],[2,71,.44],[3,74,.80,1]],
		"answers":[["baritone_note",[[0,48,.80],[1.5,46,.30],[2,43,.82],[3,46,.75]]],["alto_note",[[0,63,1.42],[2.5,65,.75],[3.5,66,.36]]],["tenor_note",[[0,58,1.42],[2.5,60,.75],[3.5,61,.36]]]],
		"final":[["wah_cornet_note",72,1.08],["alto_note",67,.98],["baritone_note",48,1.10],["trombone_note",55,.86]] },
	{ "bpm":146.0, "swing":.66, "lead":"soprano_note", "bass":"", "feel":"brushless",
		"a":[[0,79,1.61],[1.5,77,.25],[2,75,.59],[2.5,74,.25],[3,72,.64],[3.75,74,.21]],
		"b":[[0.5,75,.28],[1,77,.57],[1.5,78,.25],[2,79,.55],[2.5,82,.26],[3,81,.25],[3.25,82,.26,1],[3.5,84,.48,1]],
		"answers":[["cornet_note",[[0,67,.47],[2,65,.48],[3.5,67,.40]]],["trombone_note",[[1,48,.88],[3,55,.71]]]],
		"final":[["soprano_note",84,1.40],["cornet_note",76,.86],["trombone_note",55,1.15]] },
	{ "bpm":130.0, "swing":.54, "lead":"cornet_note", "bass":"bass_sax_note_live", "feel":"lyric",
		"a":[[.15,64,.78],[1.18,67,.67],[2.5,69,.33],[3.13,74,.88]],
		"b":[[.13,76,.86],[1.16,74,.79],[2.5,71,.34],[3.13,69,.48],[3.68,71,.31]],
		"answers":[["clarinet_note",[[1.5,72,.94],[3,77,.78]]],["trombone_note",[[0,52,1.10],[2,53,1.31]]]],
		"final":[["cornet_note",76,1.24],["clarinet_note",81,1.12],["bass_sax_note_live",48,.86]] },
	{ "bpm":185.0, "swing":.61, "lead":"clarinet_note", "bass":"bass_note", "feel":"walk",
		"a":[[0,76,.44],[0.5,77,.28],[1,79,.48],[1.5,81,.25],[2,79,.51],[2.5,76,.25],[3,74,.49],[3.5,77,.28]],
		"b":[[0,81,.43],[0.5,79,.25],[1,77,.47],[1.5,76,.26],[2,74,.24],[2.33,76,.24],[2.67,77,.24],[3,79,.53],[3.5,83,.29]],
		"answers":[["cornet_note",[[0,67,.56],[1,72,.79],[2.5,70,.27],[3,67,.63]]],["trombone_fall_note",[[0,48,.55],[1.5,55,.45],[2.5,53,.46],[3.5,55,.43]]],["tenor_note",[[1,64,.52],[3,65,.52]]]],
		"final":[["clarinet_note",84,1.11],["cornet_note",79,.96],["trombone_fall_note",48,.95]] },
]

static func description(index: int) -> String:
	return DESCRIPTIONS[index]

static func arrange(index: int, director, timeline: RefCounted, quarter: float) -> void:
	var band: Dictionary = BANDS[index]
	var resolve: Dictionary = timeline.events.back()
	var tier: int = 0 if timeline.reduced or not director.layering else director.fanfare_tier
	var kit := index != 5 and index != 1
	var lift: float = director.ensemble_intensity
	var entry := float(resolve.at)
	var crossing := INF
	var last_source := -INF
	for event in timeline.events:
		if event.kind in ["card","source"]: entry = minf(entry,event.at)
		if event.kind == "threshold": crossing = minf(crossing,event.at)
		var weight: float = event.intensity * 3 * lift
		match event.kind:
			"card":
				director.stroke(event,"rim_click" if kit else "tenor_banjo_chop",-14 + weight,event.at)
			"source":
				if tier >= 2 and event.source_value >= 12 and event.at-last_source >= .22:
					director.stroke(event,"woodblock" if kit else "tenor_banjo_chop",-19+weight,event.at)
					last_source = event.at
			"threshold":
				var drums := kit or (index == 1 and tier >= 2)
				director.stroke(event,"rimshot" if drums else "piano_chop",-6 + weight,event.at)
			"multiplier":
				if tier > 0 and event.notch in [1,4,7]:
					director.stroke(event,"ghost_note" if kit else "tenor_banjo_chop",-17 + weight,event.at)
	if tier == 0:
		director.stroke(resolve,"rim_click" if kit else "piano_chop",-12,resolve.at)
		return

	# Phrase clock runs independently of receipts, with its downbeat on the
	# amount reveal. A short capture gets a pickup and cadence, not a whole band.
	var beat := quarter if director.tempo_bpm > 0 else 60.0 / float(band.bpm)
	var swing: float = director.jazz_swing if director.jazz_swing > 0 else band.swing
	var key: int = director.harmony.call(entry) if director.harmony.is_valid() else 0
	var tonic := 0 if key < 0 else posmod(key + 6,12) - 6
	var available := maxi(1,ceili((resolve.at - entry) / beat))
	var bars := ceili(available / 4.0)
	for bar in bars:
		var origin: float = resolve.at - (bars - bar) * 4 * beat
		var phase := float(bar + 1) / bars
		var texture := smoothstep(0.0,1.0,phase) * float(tier) / 5.0
		var section := bar % 2
		var harmony_shift := 0
		if bars >= 3 and bar == bars-2: harmony_shift = 5 if index in [2,3,4,7] else 2
		if bars >= 2 and bar == bars-1 and index in [2,3,7]: harmony_shift = -5
		if bars >= 2 and bar == bars-1 and index in [4,6]: harmony_shift = 2
		var cue := resolve.duplicate()
		cue.kind = "ensemble"
		cue["bar"] = bar + 1
		cue["swing"] = swing
		var lead: String = "clarinet_note" if index == 5 and tier < 2 else band.lead
		if tier >= 4 and index == 1 and section == 1: lead = "open_note"
		var line: Array = band.a if section == 0 else band.b
		if director.jazz_scale > 0 and section == 1:
			line = scale_study(director.jazz_scale, int(line[0][1]))
		play_line(director,cue,lead,line,origin,beat,swing,entry,tonic+harmony_shift,-7.5 + 2.0*texture,index,true)
		if tier >= 2:
			for part in band.answers.size():
				if part > 0 and texture < .33: continue
				var answer: Array = band.answers[part]
				play_line(director,cue,answer[0],answer[1],origin,beat,swing,entry,tonic+harmony_shift,-13.0 + texture*3.0,index)
		rhythm(director,cue,band,origin,beat,swing,entry,crossing,tonic+harmony_shift,index,tier,texture)

	for part in mini(band.final.size(), maxi(1,tier)):
		var note: Array = band.final[part]
		var voice: String = note[0]
		if index == 5 and tier < 2 and voice == "soprano_note": voice = "clarinet_note"
		director.jazz_note(resolve,voice,int(note[1])+tonic,beat*float(note[2]),-7.0-part*1.7,resolve.at,tier >= 3,"Cadence",0.0)
	if (kit or index == 1 and crossing < INF) and tier >= 3:
		director.stroke(resolve,"crash_short",-10.0,resolve.at)

static func play_line(director, cue: Dictionary, voice: String, line: Array, origin: float, beat: float, swing: float, entry: float, tonic: int, gain: float, index: int, is_lead := false) -> void:
	for note in line:
		var at: float = origin + swing_beat(note[0],swing) * beat
		if at < entry - .01: continue
		var attack: int = director.jazz_attack if is_lead else 0
		var strong: bool = note.size() > 3 if attack == 0 else attack >= 2
		var patch := voice
		if strong and voice in ["open_note","cornet_note"] and attack != 0: patch = "brass_shout_note"
		elif strong and voice == "open_note": patch = "brass_shout_note"
		if index == 4 and strong and voice == "wah_cornet_note": patch = "muted_cornet_note"
		if attack == 3 and voice in ["soprano_note","clarinet_note","cornet_note","open_note","wah_cornet_note"] and note == line.back():
			var upper: int = int(note[1])+tonic
			director.jazz_note(cue,voice,upper-12,beat*.14,gain-2,at,false,"Register break pickup",note[0])
			director.jazz_note(cue,patch,upper,maxf(.08,(float(note[2])-.17)*beat),gain+1.8,at+.17*beat,true,"Register break",float(note[0])+.17)
			continue
		director.jazz_note(cue,patch,int(note[1])+tonic,float(note[2])*beat,gain + (1.8 if strong else 0.0),at,strong,"Accented" if strong else "Written",note[0])

static func swing_beat(onset: float, ratio: float) -> float:
	return floorf(onset)+ratio if is_equal_approx(fposmod(onset,1.0),.5) else onset

static func scale_study(scale: int, root: int) -> Array:
	var degrees: Array = SCALE_NOTES[scale]
	var result := []
	var division := 3.8 / degrees.size()
	for i in degrees.size():
		result.append([i*division,root+int(degrees[i]),division*.88])
	return result

static func rhythm(director, cue: Dictionary, band: Dictionary, origin: float, beat: float, swing: float, entry: float, crossing: float, tonic: int, index: int, tier: int, texture: float) -> void:
	var feel: String = band.feel
	var walking := (feel == "walk" and texture >= .35) or feel == "jungle" or (tier >= 4 and feel == "two" and index == 2)
	if director.jazz_bass > 0: walking = director.jazz_bass == 2
	var bass: Array = [0,4,7,9] if posmod(int(cue.bar),2) == 1 else [5,7,10,11]
	if not walking: bass = [0,0,7,7]
	if feel == "jungle": bass = [0,0,7,10]
	for count in 4:
		var at := origin + count*beat
		if at < entry - .01: continue
		var kit := index != 5 and (index != 1 or tier >= 2 and at >= crossing)
		if feel == "stop" and count >= 2: continue
		var low: String = band.bass
		if low != "" and (index != 1 or kit) and (walking or count % 2 == 0):
			var register := 48 if index == 6 else 36
			director.jazz_note(cue,low,register+tonic+int(bass[count]),beat*(.84 if walking else 1.38),-13.0+texture*2,at,false,"Walking bass" if walking else "Two-beat bass",count)
		var chop := origin + (count+swing)*beat
		if count % 2 == 1 and index != 6 and feel != "stop":
			director.jazz_note(cue,"banjo_note",67+tonic,beat*.26,-16.0+texture*2,chop,false,"Offbeat",count+.5)
		if count in [1,3] or feel in ["stop","brushless"]:
			var upper := 69 if feel == "lyric" else 67
			director.jazz_note(cue,"piano_note",upper+tonic,beat*.33,-16.0+texture*2,at,false,"Comp",count)
			director.jazz_note(cue,"piano_note",upper-5+tonic,beat*.37,-18.0+texture*2,at+.009,false,"Comp",count)
		if feel == "stop":
			director.jazz_note(cue,"piano_note",43+tonic+count*5,beat*.35,-13.0,at,false,"Stride left hand",count)
		if kit and tier >= 2:
			var kit_sound := "brush_sweep" if feel == "lyric" else "bass_drum" if feel in ["jungle","stop"] and count % 2 == 0 else "snare_edge"
			if count % 2 == 1 or feel in ["jungle","stop"]:
				director.stroke(cue,kit_sound,-17+texture*4,at)
			if tier >= 4 and feel not in ["stop","lyric"]:
				director.stroke(cue,"cymbal_tap",-19+texture*3,chop)
