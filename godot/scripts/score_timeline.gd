extends RefCounted

## Shared presentation score, in seconds from the first frame. Knots mark visible
## receipts. Interpolation between knots belongs to the display and makes no sound.
signal visual_event(event: Dictionary, actual: float)

const Meter = preload("res://scripts/capture_meter.gd")
const MULT_HOLD := .07
const MULT_DURATION := .36
var events: Array[Dictionary] = []
var cursor := 0
var reduced := false
var climax := 0.0
var finish := 0.0
var bar_size := 47
var steps: Array = []
var starts: Array[float] = []
var points := 0
var goal := 190.0
var speed := 1.0
var meter_total := 0
var multiplier := 1.0
var reveal_duration := .30
var final_laps := 0

func add(at: float, kind: String, detail := {}) -> void:
	detail.merge({"at":at,"kind":kind,"order":events.size(),"card":-1,"step":-1,
		"score_before":0,"score_after":0,"contribution":0,"mult_before":1.0,"mult_after":1.0,
		"meter_before":0.0,"meter_after":0.0,"threshold":0,"retrigger":false})
	events.append(detail)

func configure(chain: Array, meter_steps: Array, result: Dictionary, peak_at: float, _span: float, quiet := false, size := 47, playback_speed := 1.0) -> void:
	events.clear()
	starts.clear()
	cursor = 0
	steps = meter_steps
	reduced = quiet
	climax = peak_at
	speed = playback_speed
	bar_size = size
	multiplier = result.get("mult",1.0)
	points = result.get("points",result.get("capture_cassino",0))
	meter_total = result.get("meter_value",0)
	final_laps = floori(float(meter_total)/bar_size)
	reveal_duration = MULT_HOLD+MULT_DURATION if not is_equal_approx(multiplier,1) else .30 + .035*mini(final_laps,4)
	reveal_duration /= speed
	finish = 0.0 if quiet else climax+reveal_duration
	goal = maxf(1,result.get("audio_goal",190))
	var receipts := {}
	var first_at := 0.0
	for j in steps.size():
		var step: Dictionary = steps[j]
		starts.append(step.get("begin",step.at))
		if quiet or step.value == 0: continue
		if step.first:
			var begin: float = step.begin
			first_at = begin
			receipts[begin] = 0
			add(begin,"source",{"step":j,"card":step.card,"label":step.label,"group_start":begin})
		receipts[first_at] = int(receipts.get(first_at,0)) + int(step.delta)
		add(step.at,"threshold" if step.value == bar_size else "credit",{"step":j,"card":step.card,
			"label":step.label,"contribution":step.delta,"threshold":step.page+1 if step.value == bar_size else 0})
	if not quiet:
		for j in steps.size():
			if steps[j].value == 0: add(steps[j].at,"reset",{"step":j})
		for i in chain.size():
			var beat: Dictionary = chain[i]
			var ability: Dictionary = result.get("audible_cards",{}).get(i,{})
			add(beat.at,"card",{"card":i,"power":int(beat.get("style",{}).get("power",0)),
				"build":int(beat.get("build_size",0)),"special":not ability.is_empty() or beat.card.has("as_card"),
				"retrigger":bool(ability.get("echo",false)),"multiply":bool(ability.get("multiply",false))})
	if not quiet: add(climax,"climax",{"occult":bool(result.get("occult_bonus",false)),"swept":bool(result.get("swept",false))})
	if not quiet and multiplier > 1:
		for notch in range(1,9):
			var at := climax+(MULT_HOLD+MULT_DURATION*notch/8.0)/speed
			add(at,"multiplier",{"notch":notch})
	add(finish,"resolve",{"occult":bool(result.get("occult_bonus",false)),"swept":bool(result.get("swept",false))})
	events.sort_custom(func(a,b): return a.at < b.at if a.at != b.at else a.order < b.order)
	var paid := 0
	var global := 0.0
	var last_paid_bar := 0
	for i in events.size():
		var e := events[i]
		e.index = i
		e.score_before = paid
		e.meter_before = float(paid % bar_size)/bar_size
		e.meter_after = e.meter_before
		if e.step >= 0:
			var step: Dictionary = steps[e.step]
			if e.kind == "source":
				e.source_value = receipts[e.group_start]
				e.meter_after = e.meter_before
			elif e.kind == "reset":
				e.meter_before = 1.0
				e.meter_after = 0.0
			else:
				e.meter_before = float(step.value-step.delta)/bar_size
				e.meter_after = float(step.value)/bar_size
				paid += int(e.contribution)
		e.score_after = paid
		if e.threshold > 0: last_paid_bar = e.threshold
		e.bar_bonus_after = Meter.factor(last_paid_bar,result.get("peak_factor",1.0))
		e.bar_bonus_before = Meter.factor(maxi(0,last_paid_bar-1),result.get("peak_factor",1.0)) if e.threshold else e.bar_bonus_after
		if e.kind == "climax":
			e.score_after = 0
			e.mult_after = 0.0 if multiplier != 1.0 else 1.0
		if e.kind == "multiplier":
			e.mult_before = multiplier*(e.notch-1)/8.0
			e.mult_after = multiplier*e.notch/8.0
			e.score_before = roundi(points*(e.notch-1)/8.0)
			e.score_after = roundi(points*e.notch/8.0)
			e.contribution = e.score_after-e.score_before
		elif e.kind == "resolve":
			e.mult_before = multiplier
			e.mult_after = multiplier
			e.score_before = points if multiplier > 1.0 else 0
			e.score_after = points
			e.contribution = 0 # This marks completion of the count, never a second payment.
			if quiet:
				e.score_before = 0
				e.meter_before = 0.0
				e.meter_after = 1.0 if final_laps else float(meter_total%bar_size)/bar_size
				e.bar_bonus_before = 1.0
				e.bar_bonus_after = Meter.factor(final_laps,result.get("peak_factor",1.0))
				e.contribution = meter_total
				e.threshold = final_laps
				paid = meter_total
		var amount := float(e.get("source_value",e.contribution))
		var relative := amount/maxf(18,e.score_before)
		e.significance = clampf(.60*log(1+amount/18.0)+.40*minf(relative,1.5),0,1)
		var payout_share := float(paid)/maxf(1,meter_total)
		var volume := .31*log(1+paid/35.0)+.23*log(1+points*payout_share/goal)
		var rarity := float(result.get("peak_intensity",0.0))*.17*payout_share
		global = maxf(global,clampf(volume+rarity,0,1))
		e.intensity = global
		e.local = e.meter_after

func advance_visual(time: float, apply: Callable) -> void:
	while cursor < events.size() and events[cursor].at <= time:
		var event := events[cursor]
		cursor += 1
		apply.call(event)
		visual_event.emit(event,time)

func snapshot(time: float) -> Dictionary:
	var index := clampi(cursor-1,0,events.size()-1)
	# Support seeking in the lab as well as sequential play.
	if not events.is_empty() and (events[index].at > time or (index+1 < events.size() and events[index+1].at <= time)):
		var lo := 0
		var hi := events.size()
		while lo < hi:
			var mid := (lo+hi)>>1
			if events[mid].at <= time: lo = mid+1
			else: hi = mid
		index = lo-1
	var event: Dictionary = events[index] if index >= 0 and not events.is_empty() and events[index].at <= time else {}
	var meter := 0.0
	var lap := 0
	var paid := 0.0
	var source_paid := 0
	var j := starts.bsearch(time,false)-1
	if j >= 0:
		var step: Dictionary = steps[j]
		lap = step.page
		meter = float(step.value)/bar_size
		if step.value > 0:
			var progress := clampf((time-step.begin)/maxf(.0001,step.at-step.begin),0,1)
			var eased := progress
			if step.first: eased -= .34*progress*(1-progress)*(1-progress)
			if step.last or step.value == bar_size: eased += .34*progress*progress*(1-progress)
			meter = (step.value-step.delta*(1-eased))/bar_size
			source_paid = floori(step.earned-step.delta*(1-eased))
		paid = (lap+meter)*bar_size
	var dial := clampf(((time-climax)*speed-MULT_HOLD)/MULT_DURATION,0,1)
	var score := floori(paid+.00001)
	if reduced:
		score = points
		meter = 1.0 if final_laps else float(meter_total % bar_size)/bar_size
		lap = maxi(0,final_laps-1)
	elif time >= climax:
		var fraction := dial if multiplier != 1 else ease(clampf((time-climax)/reveal_duration,0,1),.33)
		score = roundi(points*fraction + .00000001)
	return {"score":score,"meter":meter,"lap":lap,"source_paid":source_paid,
		"multiplier":multiplier if reduced or multiplier == 1 else 1.0 if time < climax else dial*multiplier,
		"global":event.get("intensity",0.0),"local":meter,"card":event.get("card",-1),"step":j}
