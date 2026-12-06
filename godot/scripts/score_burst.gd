class_name ScoreBurst
extends Control

const PIXEL = preload("res://assets/art/CassinoPixel.ttf")
const HUD = preload("res://scripts/brass_hud.gd")
const Meter = preload("res://scripts/capture_meter.gd")
const COLORS = [Color("#f3ce94"), Color("#58edce"), Color("#f5c668"), Color("#fd7ac0"), Color("#fff079")]
const CARD_BURSTS = {
	"plain": {"color": Color("#e2cc9c"), "power": 0},
	"spade": {"color": Color("#a7c5fa"), "power": 1},
	"ace": {"color": Color("#80edd5"), "power": 2},
	"spade_jack": {"color": Color("#e0ebff"), "power": 3},
	"little": {"color": Color("#cfacff"), "power": 3},
	"diamond": {"color": Color("#ffbb6f"), "power": 4},
	"big": {"color": Color("#ffbb6f"), "power": 5},
}
const CENTER = Vector2(480, 310)
const SCORE_PANEL := Rect2(211,323,538,56)
const MULTIPLIER_HOLD := .07
const MULTIPLIER_COUNT_TIME := .36
const OVATIONS := ["FINE TAKE!", "TAKE A BOW!", "THAT'S A HEADLINER!", "BRING THE HOUSE DOWN!", "OFF THE CHARTS!", "ENCORE!", "ON YOUR FEET!", "STANDING OVATION!"]

const Timeline = preload("res://scripts/score_timeline.gd")
const Director = preload("res://scripts/score_director.gd")
signal presentation_finished(completed: bool)
var timeline := Timeline.new()
var orchestra: Director
var output_latency := 0.0
var presentation_complete := false
var external_clock := false
var performance_speed := 1.0
var clock_origin := -1
var clock_start := 0.0
var suspended_at := -1
var snapshot := {}
var result: Dictionary
var reduced: bool
var tier: int
var multiplier_click := 0
var elapsed := 0.0
var landed := false
var next_beat := 0
var taken := 0
var builds_taken := 0
var charge := 0.0
var chain: Array[Dictionary] = []
var faces: Array[Control] = []
var lit_faces: Array[int] = []
var quiet_groups: Array = []
var quiet_group := -1
var meter_steps: Array[Dictionary] = []
var peak_intensity := 0.0
var pace := 1.0
var credited := 0
var source_label := ""
var source_face := ""
var source_index := -1
var source_hue := Color("#fff4d8")
var source_paid := 0
var last_credit_at := -1.0
var last_fraction := 0.0
var full_at: Array[float] = []
var completed_laps := 0
var fill_fraction := 0.0
var meter_step := 0
var started_source := -1
var meter_page := 0
var climax := .34
var card_scale := 1.08
var span: float
var flying := []
var play_audio: Callable
var impact: Callable
var sparkle: Texture2D
var highlight: Texture2D
var marks_size := 17

func setup(score: Dictionary, quiet_motion: bool, tone: Callable, shake: Callable, art: GeneratedArt, brisk := false) -> void:
	result = score
	reduced = quiet_motion
	pace = .64 if brisk else 1.0
	peak_intensity = clampf(score.get("peak_intensity",0.0),0.0,1.0)
	play_audio = tone
	impact = shake
	sparkle = art.texture("spark")
	highlight = art.texture("highlight")
	var mult: float = score.get("mult", 1.0)
	tier = 4 if mult >= 20.0 else 3 if mult >= 8.0 else 2 if mult >= 3.0 else 1 if mult >= 1.5 else 0
	tier = maxi(tier, int(score.get("intensity", 0)))
	var points: int = score.get("points", 0)
	tier = maxi(tier, 4 if points >= 600 else 3 if points >= 250 else 2 if points >= 100 else 0)
	var strength := mini(24, int(score.get("take_strength", 0)))
	var marks: String = score.get("marks", "")
	while marks_size > 11 and PIXEL.get_string_size(marks, HORIZONTAL_ALIGNMENT_LEFT, -1, marks_size).x > 578:
		marks_size -= 1
	var captured_cards: Array = score.get("chain", [])
	var columns := mini(12, captured_cards.size())
	# Keep long chains within an octave, with a distinct step on every beat.
	var semitone_step := minf(1.5, 12.0 / maxf(1, captured_cards.size() - 1))
	card_scale = .62 if captured_cards.size() > 12 else .76 if columns > 8 else 1.08
	var interval := minf(.145, 2.1 / maxf(1, captured_cards.size() - 1))
	var accumulated := 0.0
	var completed_builds := 0
	for index in captured_cards.size():
		var beat: Dictionary = captured_cards[index].duplicate()
		var row := floori(float(index) / columns)
		var row_count := mini(columns, captured_cards.size() - row * columns)
		var spacing := 62.0 if columns > 8 else 74.0
		beat.center = Vector2(480 + (index % columns - (row_count - 1) * .5) * spacing, 242 - row * 45)
		beat.pitch = .94 * pow(2.0, index * semitone_step / 12.0)
		beat.pulse_at = -10.0
		beat.pulse_size = 0.0
		beat.pulse_from = 0.0
		var build_gain: int = beat.build_size
		accumulated += (1.0 + beat.style.power * .45 + build_gain * .65) * (1.0 + completed_builds * .4)
		completed_builds += int(build_gain > 0)
		# Each card adds energy. Completed builds multiply later additions.
		beat.charge = accumulated / (accumulated + 10.0)
		chain.append(beat)
	var next_at := .09 * pace
	faces.resize(chain.size())
	var entries: Array = score.get("meter_entries",[])
	var entry_index := 0
	var accounted := 0
	for index in chain.size():
		var beat := chain[index]
		beat.at = next_at
		beat.charge = clampf(beat.charge * (.86 + .14 * peak_intensity) + .25 * peak_intensity * (index + 1) / chain.size(),0,1)
		var spacing := interval * lerpf(1.18,.82,beat.charge) * (1.4 if beat.build_size > 0 or beat.style.power >= 3 else 1.0)
		next_at += .025 * pace
		while entry_index < entries.size() and entries[entry_index].card == index:
			var entry: Dictionary = entries[entry_index]
			next_at = schedule_credit(entry,accounted,next_at)
			accounted += entry.amount
			entry_index += 1
		next_at = maxf(next_at,beat.at + spacing * pace)
	# Sweep and campaign modifier entries follow the card or build that earned them.
	while entry_index < entries.size():
		var entry: Dictionary = entries[entry_index]
		next_at = schedule_credit(entry,accounted,next_at)
		accounted += entry.amount
		entry_index += 1
	if not reduced and not chain.is_empty():
		climax = next_at + (.08 + peak_intensity * .12) * pace
	if score.has("meter_value"):
		tier = mini(full_at.size(),4)
	span = .90 if reduced else .39 + climax + tier * .17 + strength * .012
	if not full_at.is_empty():
		span = 1.1 if reduced else climax + .78 + .07 * tier
	if not reduced and not is_equal_approx(mult, 1.0):
		span = maxf(span, climax + MULTIPLIER_HOLD + MULTIPLIER_COUNT_TIME + .34)
	if reduced and quiet_groups.is_empty():
		for i in chain.size(): quiet_groups.append([i])
	performance_speed = clampf(performance_speed,.45,2.5)
	if performance_speed != 1.0:
		for beat in chain: beat.at /= performance_speed
		for step in meter_steps:
			step.at /= performance_speed
			if step.has("begin"): step.begin /= performance_speed
		for i in full_at.size(): full_at[i] /= performance_speed
		climax /= performance_speed
		span /= performance_speed
		pace /= performance_speed
	timeline.configure(chain,meter_steps,score,climax,span,reduced,Meter.BAR_SIZE,performance_speed)
	if orchestra:
		orchestra.prepare_performance(timeline)
		if not reduced and orchestra.fanfare_tier >= 3:
			span = maxf(span,timeline.finish+.65)
		output_latency = 0.0 if not Engine.get_write_movie_path().is_empty() else maxf(0,AudioServer.get_output_latency())
		var initial_block := 0.0 if not Engine.get_write_movie_path().is_empty() else clampf(AudioServer.get_time_since_last_mix()+AudioServer.get_time_to_next_mix(),.004,.12)
		elapsed = minf(0.0,orchestra.first_dispatch-output_latency-initial_block-.025)
		clock_start = elapsed
		visible = elapsed >= 0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if reduced or not chain.is_empty():
		return
	var accents: Array = score.get("accents", [])
	var count := 8 + tier * 12 + strength * 2
	for index in count:
		var angle := TAU * index / count + randf_range(-.22, .22)
		var color: Color = COLORS[tier] if accents.is_empty() else accents[index % accents.size()]
		flying.append({"direction": Vector2.from_angle(angle), "speed": randf_range(64, 172 + tier * 31 + strength * 3),
			"color": color, "size": randi_range(2, 4 + tier)})

# The ledger provides the boundaries for the moving meter. Its leading edge
# travels to each payment and reaches the last pixel on the banking sound.
func schedule_credit(entry: Dictionary, start: int, at: float) -> float:
	var end: int = start + entry.amount
	var paid := start
	var owners := credit_faces(entry)
	if reduced and not owners.is_empty() and (quiet_groups.is_empty() or quiet_groups.back() != owners):
		quiet_groups.append(owners)
	while paid < end:
		@warning_ignore("integer_division")
		var page := paid / Meter.BAR_SIZE
		var low := page * Meter.BAR_SIZE
		var position_in_bar := paid - low
		var encore_speed := clampf((page - Meter.MAIN_BARS + 1) / 5.0,0,1)
		var fast_overflow := 1.0
		if result.has("capture_award") and page >= Meter.MAIN_BARS + 5:
			fast_overflow = minf(1.0,12.0 / maxf(1.0,result.meter_laps - Meter.MAIN_BARS - 5))
		var divisions := 2 if encore_speed >= .8 else 4 if encore_speed >= .4 else 8
		if paid > 0 and position_in_bar == 0:
			meter_steps.append({"at":at,"page":page,"value":0})
		@warning_ignore("integer_division")
		var notch := 1 + position_in_bar * divisions / Meter.BAR_SIZE
		var next_mark := ceili(float(notch * Meter.BAR_SIZE) / divisions)
		var stop := mini(end,low + next_mark)
		var value := stop - low
		# Later encores keep a distinct attack and release without waiting for
		# a long sample to finish before letting the next increment through.
		var begin := at
		var first := paid == start
		var interval := lerpf(.072 + peak_intensity * .019,.036,encore_speed)
		at += interval * pace * fast_overflow + (.038 * pace if first else 0.0)
		var marker := 0
		if value == next_mark and notch * 4 % divisions == 0:
			@warning_ignore("integer_division")
			marker = notch * 4 / divisions
		meter_steps.append({"at":at,"begin":begin,"first":first,"last":stop==end,"page":page,"value":value,"marker":marker,
			"label":entry.label,"card":entry.card,"faces":owners,"earned":stop-start,"delta":stop-paid})
		if value == Meter.BAR_SIZE:
			full_at.append(at)
			at += lerpf(.33 + .035 * mini(page,4) + peak_intensity * .07,.095,encore_speed) * pace * fast_overflow
		paid = stop
	return at + .008 * pace

func credit_faces(entry: Dictionary) -> Array[int]:
	var members: Array[int] = []
	var last: int = entry.card
	match entry.get("scope","card"):
		"sweep":
			for i in chain.size(): members.append(i)
		"rank":
			for i in last+1:
				if chain[i].card.rank == chain[last].card.rank: members.append(i)
		"build","builds":
			var first := 0 if entry.scope == "builds" else last
			for i in range(first,last+1):
				for j in range(i-chain[i].build_size+1,i+1): members.append(j)
		_:
			if last >= 0: members.append(last)
	return members

func bind_face(index: int, widget: Control) -> void:
	faces[index] = widget
	widget.pivot_offset = widget.size * .5
	widget.position = chain[index].center - widget.pivot_offset
	widget.visible = reduced

func strike_cards(indices: Array, at: float, strength: float) -> void:
	lit_faces.assign(indices)
	for i: int in indices:
		var beat := chain[i]
		beat.pulse_from = card_bump(beat,at)
		beat.pulse_at = at
		beat.pulse_size = strength

func card_bump(beat: Dictionary, at: float) -> float:
	var age: float = (at-beat.pulse_at) / pace
	if age < .05:
		return lerpf(beat.pulse_from,beat.pulse_size,smoothstep(0.0,.05,age))
	return beat.pulse_size * (1.0 - smoothstep(.05,.23,age))

func update_faces() -> void:
	var fade := clampf((span-elapsed)/.16,0.0,1.0)
	if reduced and not quiet_groups.is_empty():
		# The receipt stays in place. Transfer a low-contrast spot of light
		# between the contributors without bouncing, flashing or extra audio.
		var index := mini(quiet_groups.size()-1,int(elapsed / (span*.68) * quiet_groups.size()))
		if quiet_group != index:
			quiet_group = index
			lit_faces.assign(quiet_groups[index])
	for i in faces.size():
		var card := faces[i]
		if card == null: continue
		var beat := chain[i]
		var age: float = elapsed - beat.at
		if not reduced and age < 0: break
		card.visible = true
		var active := lit_faces.has(i) and (reduced or not landed)
		var light := 1.0 if active or landed and not reduced or lit_faces.is_empty() else .82
		var opacity := 1.0
		if not reduced:
			var arrival := clampf(age/(.12*pace),0,1)
			var bump := card_bump(beat,elapsed)
			var size_factor := lerpf(.74,1.0,ease(arrival,.36)) + bump
			card.scale = Vector2.ONE * size_factor
			card.position = beat.center - card.pivot_offset - Vector2(0,roundf(bump*20))
			opacity = clampf(age/(.07*pace),0,1)
		card.z_index = 1 if active else 0
		card.modulate = Color(light,light,light,opacity*fade)

func _process(delta: float) -> void:
	if presentation_complete: return
	if orchestra and is_inside_tree() and not external_clock and Engine.get_write_movie_path().is_empty():
		var clock := Time.get_ticks_usec()
		if clock_origin < 0: clock_origin = clock
		elapsed = clock_start + float(clock-clock_origin)/1000000.0
	else:
		elapsed += delta
	if orchestra:
		var next_mix := .0 if not Engine.get_write_movie_path().is_empty() else clampf(AudioServer.get_time_to_next_mix(),0,.12)
		orchestra.perform(timeline,elapsed,output_latency+next_mix)
		visible = elapsed >= 0
	timeline.advance_visual(elapsed,apply_event)
	snapshot = timeline.snapshot(elapsed)
	fill_fraction = snapshot.meter
	meter_page = snapshot.lap
	source_paid = snapshot.source_paid
	if reduced:
		credited = result.get("meter_value",0)
		completed_laps = full_at.size()
	update_faces()
	queue_redraw()
	if elapsed >= span:
		presentation_complete = true
		if orchestra: orchestra.finish_performance()
		presentation_finished.emit(true)

func apply_event(event: Dictionary) -> void:
	match event.kind:
		"card":
			var beat := chain[event.card]
			taken += int(beat.taken)
			builds_taken += int(beat.build_size > 0)
			charge = beat.charge
			var cue := "prize" if beat.style.power >= 3 else "accent" if beat.build_size > 0 or beat.style.power >= 2 else "card"
			strike_cards([event.card],event.at,.125+.04*beat.charge)
			play_audio.call(cue,charge,beat.pitch)
			next_beat = event.card+1
		"source":
			meter_step = event.step
			begin_credit(meter_steps[event.step])
		"credit","threshold","reset":
			meter_step = event.step
			apply_credit(meter_steps[event.step])
			meter_step += 1
		"multiplier":
			multiplier_click = event.notch
			play_audio.call("multiplier",charge,1.0+.95*event.notch/8.0)
		"climax","resolve":
			if landed: return
			landed = true
			if reduced and result.get("swept",false):
				play_audio.call("sweep_till",charge,1.0)
			elif reduced and full_at.size() > 0:
				play_audio.call("meter_full",full_at.size(),1.0)
			elif chain.is_empty() or tier >= 1:
				play_audio.call("impact_"+str(tier),charge)
			if not reduced and tier >= 1: impact.call(tier)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED: suspended_at = Time.get_ticks_usec()
	if what == NOTIFICATION_UNPAUSED and suspended_at >= 0 and clock_origin >= 0:
		clock_origin += Time.get_ticks_usec()-suspended_at
		suspended_at = -1

func cancel_presentation() -> void:
	if presentation_complete: return
	presentation_complete = true
	if orchestra: orchestra.stop_performance()
	set_process(false)
	presentation_finished.emit(false)

func _exit_tree() -> void:
	cancel_presentation()

func begin_credit(step: Dictionary) -> void:
	if not step.first or started_source == meter_step: return
	started_source = meter_step
	source_label = step.label
	match source_label:
		"Sweep": play_audio.call("sweep_till",charge,1.0)
		"Build combination": play_audio.call("combo_run",charge,1.0)
		"Four of a kind": play_audio.call("four_kind",charge,1.0)
	source_index = step.card
	source_face = Meter.Rules.label(chain[step.card].card) if step.card >= 0 else ""
	source_hue = chain[step.card].style.color if step.card >= 0 else COLORS[4]
	source_paid = 0
	# The reveal itself already gives a plain card its lift. Prizes, sets,
	# builds and later card abilities get their own identifiable second bump.
	if step.label == "Card":
		lit_faces.assign(step.faces)
	else:
		strike_cards(step.faces,step.begin,.115 + .06*charge + .025*peak_intensity)

func apply_credit(step: Dictionary) -> void:
	meter_page = step.page
	fill_fraction = float(step.value) / Meter.BAR_SIZE
	if step.value == 0:
		last_fraction = 0.0
		return
	begin_credit(step)
	last_fraction = float(step.value-step.delta)/Meter.BAR_SIZE
	credited += step.delta
	source_paid = step.earned
	last_credit_at = step.at
	# Keep climbing across bar resets. The longest encores approach two octaves.
	var paid_bars := float(credited) / Meter.BAR_SIZE
	var pitch := .73 * pow(2.0, 2.0 * paid_bars / (paid_bars + 3.0))
	if step.value == Meter.BAR_SIZE:
		completed_laps += 1
		play_audio.call("meter_full",completed_laps,pitch)
	elif step.marker: play_audio.call("meter_rise",step.marker,pitch)
	else: play_audio.call("meter_step",charge,pitch)

func displayed_multiplier(stage: float) -> float:
	var multiplier: float = result.mult
	if reduced or is_equal_approx(multiplier, 1.0):
		return multiplier
	return multiplier * multiplier_progress(stage)

func multiplier_progress(stage: float) -> float:
	return clampf((stage*performance_speed - MULTIPLIER_HOLD) / MULTIPLIER_COUNT_TIME, 0.0, 1.0)

func _draw() -> void:
	if result.is_empty():
		return
	var color: Color = COLORS[tier].lerp(Color("#ffe5a0"),.28 * peak_intensity)
	var exit_alpha := clampf((span - elapsed) / .17, 0.0, 1.0)
	var stage := maxf(0, elapsed - climax)
	if not reduced:
		draw_chain()
		draw_group_impact(stage)
	draw_attribution(exit_alpha)
	if stage > 0 and stage < .72 and not reduced and tier >= 2:
		var pulse := clampf(stage / .72, 0, 1)
		if tier == 4 and pulse < .55:
			var blast := PackedVector2Array()
			for index in 32:
				var radius := (105.0 if index % 2 == 0 else 58.0) * sin(pulse / .55 * PI)
				var ray := Vector2.from_angle(TAU * index / 32.0) * radius
				blast.append(CENTER + ray * Vector2(1.7, .78))
			if pulse > .01 and pulse < .54:
				draw_colored_polygon(blast, Color(1.0, .63, .21, .70 * (1.0 - pulse / .55)))
		for side in [-1, 1]:
			var origin := CENTER + Vector2(side * 92, 22)
			# Low dust rolls along the felt while the sparks rise above it.
			for puff in range(tier * 3):
				var angle := puff * 2.4
				var drift := Vector2(side * (32 + puff * 7) * pulse, -36 * pulse + sin(angle) * 14)
				draw_circle((origin + drift).snapped(Vector2(3, 3)), (5 + puff % 4 * 3) * (1 + pulse), Color(color.darkened(.35), (1-pulse)*.26))
			if tier >= 3 and pulse < .68:
				var arc := PackedVector2Array()
				for step in range(9):
					var snap := floorf(stage * 11)
					var point := origin + Vector2(side * step * (11 + pulse * 7), -step * 6 + sin(step*5.1+snap)*12)
					arc.append(point.snapped(Vector2(2, 2)))
				draw_polyline(arc, Color(color, exit_alpha*.8), 4)
				draw_polyline(arc, Color(Color.WHITE, exit_alpha), 1)
			if tier == 4 and pulse < .7:
				draw_arc(origin, 9 + pulse * 116, 0, TAU, 24, Color(color, 1-pulse), 5)
	if stage > 0 and stage < .72 and not reduced and tier >= 2:
		var wave := clampf(stage / .44, 0, 1)
		var glow := sin(wave * PI) * (.045 + tier * .022) * exit_alpha
		draw_rect(Rect2(0, 0, 960, 600), Color(color, glow))
		for ring in range(tier - 1):
			var spread := Vector2(144 + 168 * wave + ring * 19, 50 + 104 * wave + ring * 11)
			draw_rect(Rect2(CENTER - spread, 2 * spread), Color(color, (1 - wave) * .26 * exit_alpha), false, 2)
	if stage > 0 and not reduced and result.get("swept", false):
		var sweep := clampf(stage / .46, 0.0, 1.0)
		if sweep < 1.0:
			for side in [-1, 1]:
				var edge: float = CENTER.x + side * sweep * 480
				draw_line(Vector2(edge - side * 68, 413), Vector2(edge, 413), Color(color, .86 * (1.0 - sweep)), 4)
	if stage > 0 and chain.is_empty():
		for spark in flying:
			var distance: float = 35 + spark.speed * minf(stage, .65)
			var rim := Vector2(spark.direction.x * tier * 30, spark.direction.y * tier * 12)
			var at: Vector2 = (CENTER + rim + spark.direction * distance + Vector2(0, 28 * stage * stage)).snapped(Vector2(2, 2))
			var fade := exit_alpha * clampf(1.1 - stage, 0, 1)
			if sparkle and spark.size >= 4:
				draw_texture_rect(sparkle, Rect2(at - Vector2.ONE * 2, Vector2.ONE * (spark.size + 5)), false, Color(spark.color, fade))
			else:
				draw_rect(Rect2(at, Vector2.ONE * spark.size), Color(spark.color, fade))
	var kick := 0.0 if reduced else sin(clampf(stage * 10, 0.0, PI)) * (3 + tier * 2)
	var beat_pulse := 0.0
	if not reduced and next_beat > 0:
		var age: float = elapsed - chain[next_beat - 1].at
		beat_pulse = sin(PI * clampf(age / .16, 0, 1)) * (2 + 6 * charge)
	kick += beat_pulse
	var area := SCORE_PANEL.grow_individual(kick,0,kick,0)
	draw_rect(area.grow(5), Color(color, exit_alpha * .22))
	draw_receipt_frame(area,HUD.LACQUER,color,exit_alpha)
	if not meter_steps.is_empty():
		draw_meter(SCORE_PANEL,exit_alpha)
	if highlight and tier >= 3 and not reduced:
		var shine := Color(1, 1, 1, exit_alpha * .8)
		draw_texture_rect(highlight, Rect2(area.position + Vector2(-22, 0), Vector2(42, 42)), false, shine)
		draw_texture_rect(highlight, Rect2(area.end - Vector2(22, 45), Vector2(42, 42)), false, shine)
	var marks: String = result.get("marks", "")
	var finale: String = result.get("finale", "")
	var final_frame := reduced or elapsed >= climax
	var receipt := ""
	if final_frame and completed_laps > 0:
		receipt = "%d FULL BAR%s" % [completed_laps, "S" if completed_laps > 1 else ""]
		if result.has("capture_award"):
			receipt += "   ·   %d CAMPAIGN POINTS" % result.points
		elif result.has("subtotal"):
			receipt += "   ·   %d × %.2f BONUS" % [result.subtotal, result.meter_factor]
		if not finale.is_empty():
			receipt += "   ·   " + finale
	elif final_frame and not finale.is_empty():
		receipt = finale + ("  ·  SWEEP" if result.get("swept", false) else "")
	if final_frame and result.get("qualifier_factor",1.0) > 1.0:
		if not receipt.is_empty(): receipt += "   ·   "
		receipt += "DRINK ×%.2f" % result.qualifier_factor
	if not reduced and elapsed < climax and not chain.is_empty():
		marks = "%d TAKEN" % taken if taken > 0 else ""
		if builds_taken > 0:
			marks += "  ·  %d BUILD%s TAKEN" % [builds_taken, "S" if builds_taken != 1 else ""]
	if not marks.is_empty() or not receipt.is_empty():
		var banner := Rect2(180, 280 if not receipt.is_empty() else 285, 600, 38 if not receipt.is_empty() else 33)
		draw_receipt_frame(banner,HUD.FELT,HUD.BRONZE,exit_alpha)
		var baseline := 295.0 if not receipt.is_empty() else 307.0
		ink(marks, Vector2(480, baseline - beat_pulse * .35), marks_size + roundi(beat_pulse * .45), Color(color, exit_alpha))
		if not receipt.is_empty():
			var receipt_size := 17
			while receipt_size > 11 and PIXEL.get_string_size(receipt,HORIZONTAL_ALIGNMENT_LEFT,-1,receipt_size).x > 578:
				receipt_size -= 1
			ink(receipt, Vector2(480, 313), receipt_size, Color("#fff4d8", exit_alpha))
	var full_title := full_bar_title()
	if completed_laps > 0:
		var age := elapsed - full_at[completed_laps-1]
		var hue: Color = COLORS[mini(completed_laps,COLORS.size()-1)]
		if not reduced and full_title != "" and age >= 0 and age < .32 + .035 * mini(completed_laps-1,4):
			draw_ovation(full_title,completed_laps,age,hue,exit_alpha)
			return
	if not final_frame and not meter_steps.is_empty():
		var track := Meter.BAR_SIZE if holding_full_bar() else mini(Meter.BAR_SIZE-1,floori(fill_fraction * Meter.BAR_SIZE + .00001))
		var reason := source_label.to_upper()
		if source_face != "": reason = source_face if source_label == "Card" else source_face + " · " + reason
		var caption := reason + "   +" + str(source_paid)
		if source_label.is_empty(): caption = "COUNTING THE TAKE"
		var size_px := 21 if PIXEL.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x <= 504 else 16
		while size_px > 11 and PIXEL.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x > 504:
			size_px -= 1
		ink(caption,Vector2(480,349),size_px,Color(source_hue,exit_alpha))
		ink("METER %d / %d   ·   BAR %d   ·   %d TALLIED" % [track,Meter.BAR_SIZE,meter_page+1,snapshot.get("score",0)],Vector2(480,370),15,Color("#fff4d8",exit_alpha))
		return
	if not result.has("base"):
		ink(result.get("actor", "Table"), Vector2(480, 350), 22, Color(Color.WHITE, exit_alpha))
		var note := "BUILD ANNOUNCED" if result.get("play_type") == "build" else "CAPTURED"
		if result.get("capture_cassino",0) > 0:
			note = "%d CASSINO POINT%s" % [result.capture_cassino,"" if result.capture_cassino == 1 else "S"]
		ink(result.get("signature_text",note),Vector2(480,372),14,Color(color,exit_alpha))
		return
	var header := "CAPTURE"
	if completed_laps > 0:
		header = "SWEEP!" if result.get("swept",false) else "CAPTURE PAID"
		if full_title != "": header = full_title
	if elapsed < climax and not reduced: header = "ON THE METER" if completed_laps == 0 else "%d FULL BAR%s" % [completed_laps,"S" if completed_laps > 1 else ""]
	if not reduced and elapsed >= climax and not result.triggers.is_empty() and stage < .54 and tier > 0:
		var line := mini(result.triggers.size() - 1, int(stage / .18))
		var detail: String = result.triggers[line]
		if PIXEL.get_string_size(detail, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x <= 310:
			header = detail
	ink(header, Vector2(394, 342), 16, Color(color, exit_alpha))
	var show_multiplier := final_frame
	ink(str(result.base) + " BASE", Vector2(320 if show_multiplier else 394, 367), 14, Color("#fff4d8", exit_alpha))
	if show_multiplier:
		ink("×%.2f" % snapshot.get("multiplier",displayed_multiplier(stage)), Vector2(456, 369), 25, Color(color, exit_alpha))
	if final_frame:
		var payoff := "+" + str(snapshot.get("score",0))
		var big_size := 30 + tier * 2 + roundi(kick / 3)
		if tier >= 2 and not reduced:
			ink(payoff, Vector2(654, 363), big_size, Color(color, exit_alpha * .7))
		ink(payoff, Vector2(654, 361), big_size, Color("#fff4d8", exit_alpha))

func draw_receipt_frame(area: Rect2, fill: Color, rim: Color, alpha: float) -> void:
	var x := roundf(area.position.x)
	var y := roundf(area.position.y)
	var right := roundf(area.end.x)
	var bottom := roundf(area.end.y)
	var outline := PackedVector2Array([
		Vector2(x+6,y),Vector2(right-6,y),Vector2(right-6,y+2),Vector2(right-3,y+2),
		Vector2(right-3,y+5),Vector2(right,y+5),Vector2(right,bottom-5),
		Vector2(right-3,bottom-5),Vector2(right-3,bottom-2),Vector2(right-6,bottom-2),
		Vector2(right-6,bottom),Vector2(x+6,bottom),Vector2(x+6,bottom-2),Vector2(x+3,bottom-2),
		Vector2(x+3,bottom-5),Vector2(x,bottom-5),Vector2(x,y+5),Vector2(x+3,y+5),
		Vector2(x+3,y+2),Vector2(x+6,y+2)])
	draw_colored_polygon(outline,Color(fill,alpha*.96))
	outline.append(outline[0])
	draw_polyline(outline,Color(rim,alpha),2)

func full_bar_title() -> String:
	if not holding_full_bar(): return ""
	var lap := completed_laps
	if lap == full_at.size():
		var feat: String = result.get("finale","")
		if result.get("swept",false):
			if lap >= 6: return "A SWEEP FOR THE AGES!"
			if lap >= 4: return "HOLY SMOKES!"
			if lap >= 2: return "CLEAN SWEEP!"
		if feat != "": return feat + "!"
	if lap <= OVATIONS.size(): return OVATIONS[lap - 1]
	return "ENCORE!"

func holding_full_bar() -> bool:
	return completed_laps > 0 and is_equal_approx(fill_fraction, 1.0) and (reduced or meter_page + 1 == completed_laps)

func draw_meter(area: Rect2, alpha: float) -> void:
	var trough := Rect2(area.position.x,area.end.y+2,area.size.x,9)
	var page := maxi(0,completed_laps-1) if reduced else meter_page
	var hue: Color = COLORS[mini(page+1,COLORS.size()-1)].lerp(Color("#fff2b4"),peak_intensity*.32)
	draw_rect(trough.grow(1),Color(hue.darkened(.5),alpha))
	draw_rect(trough,Color(HUD.WALNUT,alpha))
	var width := roundf(trough.size.x * fill_fraction)
	if not holding_full_bar(): width = minf(width,trough.size.x-1)
	if width > 0:
		var fill := Rect2(trough.position,Vector2(width,trough.size.y))
		draw_rect(fill,Color(hue,alpha))
		draw_rect(Rect2(fill.position,Vector2(width,2)),Color(hue.lightened(.6),alpha))
		draw_rect(Rect2(fill.end-Vector2(minf(width,4),trough.size.y),Vector2(minf(width,4),trough.size.y)),Color(Color.WHITE,alpha))
		if not reduced and last_fraction < fill_fraction:
			var fresh := clampf(1.0 - (elapsed - last_credit_at) / .12,0,1)
			var front := fill.position.x + roundf(fill.size.x * last_fraction / fill_fraction)
			draw_rect(Rect2(front,fill.position.y,fill.end.x-front,fill.size.y),Color(source_hue.lightened(.55),alpha*fresh*.23))
		if not reduced and fill_fraction < 1.0:
			for i in range(3):
				var gleam := minf(width, 7.0 + 5.0 * i)
				draw_rect(Rect2(fill.end.x - gleam, fill.position.y + 2 + i, gleam, 1), Color(Color.WHITE, alpha * (.78 - i * .17)))
	for i in range(1,16):
		var x := trough.position.x + roundf(trough.size.x * i / 16.0)
		draw_line(Vector2(x,trough.end.y-3),Vector2(x,trough.end.y),Color(Color("#251d30"),alpha*.75),1)
	for marker in range(1, 4):
		var point := ceilf(marker * Meter.BAR_SIZE / 4.0) / Meter.BAR_SIZE
		var x := trough.position.x + roundf(trough.size.x * point)
		var lit := fill_fraction >= point
		var marker_colour := Color.WHITE if lit else hue.darkened(.6)
		draw_rect(Rect2(x-2,trough.position.y,4,3),Color(marker_colour,alpha))
		draw_rect(Rect2(x-1,trough.position.y+3,2,2),Color(marker_colour,alpha))

func draw_ovation(stamp: String, lap: int, age: float, hue: Color, alpha: float) -> void:
	# Each successive packed house adds another bank of lights to the marquee.
	var banks := (1 << mini(lap-1,3)) + roundi(6 * peak_intensity)
	var flare := clampf(1.0-age/.36,0,1)
	for side in [-1,1]:
		for i in banks:
			var pos := Vector2(480+side*(232-i*10),348+sin(i*PI*.5)*7)
			var size_px := 3.0+flare*3
			draw_rect(Rect2(pos-Vector2.ONE*size_px,Vector2.ONE*2*size_px),Color(hue,alpha*(.7+.3*cos(age*12-i*.6))))
		var rays := mini(31,2+banks*2)
		for i in rays:
			var dir := Vector2(side*cos((i+.5)/rays*2.2-1.1),sin((i+.5)/rays*2.2-1.1))
			var origin := Vector2(480+side*257,349)
			var ray := origin+dir*(10+age*(105+mini(lap,16)*9+peak_intensity*115)+(i%3)*4)
			draw_line(ray.snapped(Vector2(2,2)),(ray+dir*(4+flare*(4+banks))).snapped(Vector2(2,2)),Color(hue,alpha*flare),2)
		if lap >= 2:
			var hub := Vector2(480+side*280,349)
			for spoke in 3:
				var angle := age*(7+lap)+spoke*TAU/3
				draw_arc(hub,14+flare*7,angle,angle+1.35,8,Color(hue,flare),3)
			if lap >= 3:
				var bolt := PackedVector2Array()
				for step in 9:
					var bend := sin(step*2.4+floorf(age*12))*minf(step,8-step)*3
					bolt.append((hub+Vector2(side*step*7,bend-step*3)).snapped(Vector2(2,2)))
				draw_polyline(bolt,Color(hue,flare),5)
				draw_polyline(bolt,Color(Color.WHITE,flare),2)
	if lap >= 2:
		# The bolt terminates at the full end of the actual meter trough.
		var contact := Vector2(SCORE_PANEL.end.x,SCORE_PANEL.end.y+6)
		var bolt := PackedVector2Array()
		for segment in 13:
			var fraction := segment/12.0
			var kink := sin(segment*7.3+lap)*sin(PI*fraction)*26
			bolt.append((contact+Vector2(85*(1-fraction)+kink,-240*(1-fraction))).snapped(Vector2(2,2)))
		if age < .17:
			draw_polyline(bolt,Color(hue,flare*.85),8)
			draw_polyline(bolt,Color(Color.WHITE,flare),3)
		draw_arc(contact,5+age*330,0,TAU,40,Color(hue,flare),3)
		for i in mini(52,12+lap*8):
			var direction := Vector2.from_angle(i*2.4)
			var shard := contact+direction*(6+age*(95+(i%7)*43))+Vector2.DOWN*age*age*160
			draw_rect(Rect2(shard.snapped(Vector2(2,2)),Vector2(3+i%4,3)),Color(hue if i%3 else Color.WHITE,flare))
	var type_size := roundi(23 + mini(lap,4)*1.5 + flare*2 + peak_intensity*3)
	ink(stamp,Vector2(480,349),type_size,Color(hue,alpha))
	var detail := "FULL BAR  %d" % lap
	if result.has("meter_factor"):
		var peak_factor: float = result.get("peak_factor",1.0)
		var dial := lerpf(Meter.factor(lap - 1,peak_factor),Meter.factor(lap,peak_factor),clampf(age / .17,0,1))
		detail += "     ×%.2f BONUS" % dial
	ink(detail,Vector2(480,370),16,Color(Color("#fff4d8"),alpha))

func draw_group_impact(stage: float) -> void:
	if stage <= 0 or stage >= .62:
		return
	var pulse := stage / .62
	var fade := 1.0 - pulse
	if result.get("rank_sets", 0) > 0:
		for index in 4:
			var direction := Vector2.from_angle(TAU * index / 4.0 + PI / 4.0)
			var at := CENTER + direction * Vector2(206, 86) * (1 + pulse)
			var corners := PackedVector2Array([at - Vector2(0, 23), at + Vector2(16, 0), at + Vector2(0, 23), at - Vector2(16, 0), at - Vector2(0, 23)])
			draw_polyline(corners, Color("#fff1b9", fade), 3)
	var layers := mini(5, int(result.get("large_builds", 0)))
	if layers > 0:
		for index in layers + 2:
			var lift := 22.0 * index + pulse * 110
			var spread := 100.0 + pulse * 185 + index * 12
			var at := CENTER - Vector2(0, 60 + lift)
			var crest := PackedVector2Array([at + Vector2(-spread, 12), at + Vector2(-spread * .75, 0), at + Vector2(spread * .75, 0), at + Vector2(spread, 12)])
			draw_polyline(crest, Color("#ffcf8a", fade * .8), 3)

func draw_attribution(alpha: float) -> void:
	if landed and not reduced: return
	for i in lit_faces:
		var face := faces[i]
		if face == null: continue
		var center := face.position + face.pivot_offset
		var bounds := face.pivot_offset * face.scale + Vector2(3,3)
		var tint: Color = chain[i].style.color if lit_faces.size() == 1 else COLORS[2]
		for side in [-1,1]:
			var x := roundf(center.x + side * bounds.x)
			for edge in [-1,1]:
				var corner := Vector2(x,roundf(center.y + edge*bounds.y))
				draw_line(corner,corner - Vector2(side*7,0),Color(tint,alpha),2)
				draw_line(corner,corner - Vector2(0,edge*6),Color(tint,alpha),2)

func draw_chain() -> void:
	for index in next_beat:
		var beat := chain[index]
		var age: float = elapsed - beat.at
		var center: Vector2 = beat.center
		var power: int = beat.style.power
		var hue: Color = beat.style.color
		var energy: float = beat.charge
		var crest := peak_intensity * (index + 1) / chain.size()
		if index > 0:
			var previous: Vector2 = chain[index - 1].center
			var bend := (previous + center) / 2 + Vector2(0, -24 - energy * 12)
			var link := PackedVector2Array([previous, bend, center])
			var light := clampf(1.0 - age / .23, 0.0, 1.0)
			var afterglow := clampf((climax + .35 - elapsed) / .35, 0.0, 1.0)
			draw_polyline(link, Color(hue, afterglow * (.15 + light * .75)), 1 + energy * 6)
		var duration := .23 + energy * .24
		if age >= duration:
			continue
		var progress := age / duration
		var fade := 1.0 - progress
		var radius := 20.0 + progress * (19 + 13 * power + energy * 48 + 27 * crest)
		draw_arc(center, radius, 0, TAU, 24, Color(hue, fade * .85), 2 + energy * 4)
		if beat.build_size > 0:
			var outline := Vector2(27, 36) * card_scale + Vector2.ONE * (2 + progress * 10)
			for member in range(index - beat.build_size + 1, index + 1):
				var member_center: Vector2 = chain[member].center
				draw_rect(Rect2(member_center - outline, outline * 2), Color("#ffcf8a", fade * .84), false, 2 + energy * 4)
		var rays := 5 + power * 2 + roundi(energy * 11 + 18 * crest)
		for ray in rays:
			var direction := Vector2.from_angle(TAU * ray / rays + power * .4)
			var start := center + direction * radius
			draw_line(start.snapped(Vector2(2, 2)), start + direction * (6 + power * 3 + energy * 14) * fade, Color(hue, fade), 1 + power * .6 + energy * 2)

		if power >= 3:
			var diamond := PackedVector2Array([center - Vector2(0, radius), center + Vector2(radius, 0), center + Vector2(0, radius), center - Vector2(radius, 0), center - Vector2(0, radius)])
			draw_polyline(diamond, Color(hue, fade * .8), 2.0)
		if power >= 4:
			draw_arc(center, radius * .82, 0, TAU, 24, Color(hue, fade), 3.0)

func ink(message: String, center: Vector2, font_size: int, color: Color) -> void:
	var width := PIXEL.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(PIXEL, center - Vector2(width / 2, 0), message, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
