extends "res://scripts/score_orchestra.gd"

const Vocabulary = preload("res://scripts/score_vocabulary.gd")
const Bank = preload("res://scripts/score_patch_bank.gd")
const GROUPS := {
	"pop":"ScoreTransients", "metal":"ScoreTransients", "accumulation":"ScoreTransients",
	"impact":"ScoreMultipliers", "multiply":"ScoreMultipliers",
	"retrigger":"ScoreSpecial", "special":"ScoreSpecial", "occult":"ScoreSpecial",
	"milestone":"ScoreMilestones", "riser":"ScoreRise", "release":"ScoreResolution"
}
const LIMITS := {"ScoreTransients":5,"ScoreMultipliers":3,"ScoreSpecial":4,"ScoreRise":2,"ScoreMilestones":2,"ScoreResolution":2}
const GRAMMAR := {
	"card":"pop", "accent":"metal", "prize":"metal", "bonus":"metal",
	"multiplier":"impact", "multiply":"multiply", "retrigger":"retrigger", "special":"special",
	"accumulation":"accumulation", "combo_run":"multiply", "four_kind":"multiply",
	"sweep_till":"multiply", "meter_full":"milestone", "jackpot":"riser",
	"release":"release", "occult":"occult", "finish":"pop"
}
const GAIN := {"pop":-7.0,"metal":-9.0,"accumulation":-15.0,"impact":-7.0,"multiply":-6.0,
	"retrigger":-9.0,"special":-7.0,"occult":-6.0,"milestone":-6.0,"riser":-14.0,"release":-5.0}
var live := false
var modulation := .5
var wet := .5
var now := 0.0
var intensity := 0.0
var credited := 0.0
var velocity := 0.0
var bags := {}
var recent := {}
var active := {}
var pending: Array[Dictionary] = []
var event_times := {}
var last_primary := -1.0
var duck_until := -1.0
var last_jackpot := -1

static func group_for(family: String) -> String:
	return GROUPS[family]

func begin() -> void:
	reset_performance()
	now = 0
	intensity = 0
	credited = 0
	velocity = 0
	last_primary = -1
	duck_until = -1
	last_jackpot = -1
	active.clear()
	event_times.clear()
	pending.clear()

func advance(time: float, energy: float, paid: float) -> void:
	var delta := maxf(0,time-now)
	if delta > 0:
		velocity = lerpf(velocity,maxf(0,paid-credited)/delta,1-exp(-delta*5))
	now = time
	credited = paid
	intensity = clampf(energy,0,1)
	while not pending.is_empty() and pending[0].at <= now:
		var event: Dictionary = pending.pop_front()
		voice(event.family,event.pitch,event.gain)

func cue(event: String, pitch := 1.0) -> void:
	if not output.is_valid() or not GRAMMAR.has(event): return
	var family: String = GRAMMAR[event]
	# Sparse rotary counter teeth sit between more prominent card and bar attacks.
	if family == "accumulation" and (now-last_primary < .064 or now-float(event_times.get(event,-1.0)) < lerpf(.22,.105,intensity)):
		return
	event_times[event] = now
	if family in ["multiply","impact","milestone","release"]:
		duck_until = now + (.17 if family == "release" else .105)
	if family != "accumulation": last_primary = now
	voice(family,pitch,0)
	if not layering: return
	if family == "milestone" and intensity >= .53:
		var stage := floori(intensity*3)
		if stage > last_jackpot:
			last_jackpot = stage
			schedule("riser",.10,1,-2)
	elif event in ["combo_run","four_kind"]:
		# Two metal locks closing in succession distinguish a completed set
		# from the single low answer after an increased multiplier.
		schedule("metal",.048,1,-3)
		schedule("metal",.12,1,-1)
	elif event == "sweep_till":
		schedule("accumulation",.06,1,4)
	elif family == "multiply" and intensity > .38:
		schedule("impact",.075,.87,-5)
	elif family == "release" and intensity > .70:
		schedule("special",.14,.88,-6)

func schedule(family: String, delay: float, pitch: float, gain: float) -> void:
	var entry := {"at":now+delay,"family":family,"pitch":pitch,"gain":gain}
	var i := pending.size()
	while i > 0 and pending[i-1].at > entry.at: i -= 1
	pending.insert(i,entry)

func choose(family: String) -> String:
	var bag: Array = bags.get(family,[])
	if bag.is_empty():
		bag.assign(Vocabulary.FAMILIES[family])
	var history: Array = recent.get(family,[])
	var choices: Array = []
	var total := 0.0
	for id in bag:
		# Preserve variety across bag boundaries even on short, successive takes.
		if bag.size() > 1 and id in history: continue
		var position := float(Vocabulary.FAMILIES[family].find(id))/maxf(1,Vocabulary.FAMILIES[family].size()-1)
		total += .55 + .9*(1.0-absf(intensity-position))
		choices.append([id,total])
	var selected: String = bag[0]
	var roll := rng.randf()*total
	for option in choices:
		if roll <= option[1]:
			selected = option[0]
			break
	bag.erase(selected)
	bags[family] = bag
	history.append(selected)
	if history.size() > 1: history.pop_front()
	recent[family] = history
	return selected

func voice(family: String, pitch: float, trim: float) -> void:
	if not output.is_valid(): return
	var bus := group_for(family)
	var ends: Array = active.get(bus,[])
	for i in range(ends.size()-1,-1,-1):
		if ends[i] <= now: ends.remove_at(i)
	if ends.size() >= int(LIMITS[bus]) and family in ["accumulation","riser","metal"]: return
	var id := choose(family)
	var stream: AudioStreamWAV = Bank.sample(id,intensity) if live else Vocabulary.sound(id,intensity,modulation,wet)
	if not stream: return
	var tuning := rng.randf_range(.976,1.024)
	match family:
		"pop","retrigger": tuning *= clampf(pitch,.92,1.35) * (1+.09*intensity)
		"impact","milestone","release": tuning *= 1.02-.17*intensity
		"accumulation": tuning *= 1+minf(.15,velocity*.0005)
	var gain := float(GAIN[family])+trim
	if bus == "ScoreTransients" and now < duck_until: gain -= 5.5
	ends.append(now + stream.get_length()/tuning)
	active[bus] = ends
	output.call(stream,gain,tuning,bus)
