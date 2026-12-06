extends RefCounted

const KEY := "investigation/hour_under_glass"
const TITLE := "The hour under glass"
const SITE := "carriage"
const SERVER := "Leo Birch"
const PURSER := "The purser"
const NOTICE := "Inspect the shift records"
const ASK_EDWIN := "Why did the porters bring you their pay envelopes?"
const ASK_LEO := "When did the unloading crew actually finish?"
const ASK_ARTHUR := "The two vouchers were punched together. Why do the clocks disagree?"
const REPORT := "I’ve brought the Night Mail timings."
const OPENING := "The porters finished unloading at noon. The pay clerk docked their last quarter because the platform clock said eleven forty-five. My watch still said noon and the platform dial was right again by tea. The shift records are beside the Night Mail service hatch. Leo carried the vouchers from the crew. Ask him when he got them."
const EDNA_OPENING := "The porters showed me their shortened pay envelopes while you were at the workbench. They finished at noon. The platform dial said eleven forty-five, but I heard the booking office strike twelve. The shift records are beside the Night Mail service hatch. Leo carried the vouchers from the crew."
const LEO := "I took the joined vouchers to both counters when the crew stopped at noon. The booking clerk wrote twelve on her half. The platform checker looked straight at his clock and wrote eleven forty-five on the other. The same punch went through both halves. I saw the apprentice on the ladder earlier but I couldn't hear who sent him."
const LEO_GUARDED := "Both vouchers came off my tray. I handed them over together when the unloading ended. I didn't write either time. That's all I'll put my name to."
const VOUCHERS := "Engine 17, end of unloading. The two card edges fit and the same clover punch cuts through both. The booking office stamped 12:00. The platform checker wrote 11:45. The pay clerk crossed out the last fifteen minutes on the attached crew sheet."
const OFFICE_ORDER := "‘Clock case. Noon pay run. Set platform dial a quarter back before the checker signs, then restore it before the afternoon boat.’ The station supervisor signed the order. The apprentice initialled the box marked Work done. Both names are legible."
const ORIGINAL_CERTIFICATION := "‘Both clocks checked before noon vouchers passed to wages.’ Signed Arthur Beck on the back of the platform copy."
const OFFICE_COPY := "Leo's tray docket records two joined vouchers delivered together. The booking clerk signed for the pair at noon. It does not name anyone who touched the clock."
const ARTHUR := "The supervisor borrowed the case key from me and sent the apprentice up the ladder. I wrote that the two were checked because I saw the boy initial the order. I didn't compare the clocks. The order is still with the office copy. I'll correct my signature if the boy's home address stays out of the notice."
const ASSESSMENT := [
	["Why did the two vouchers show different times?",[
		"The crews finished on different trains.",
		"The platform clock was a quarter-hour slow when both vouchers were stamped.",
		"The booking office stamped the pair after the crew had gone."],1],
	["Who authorised the change to the platform clock?",[
		"The apprentice decided to alter it for himself.",
		"Leo Birch sent the apprentice up the ladder.",
		"The station supervisor signed the instruction."],2]
]
const FILINGS := [
	["notice","Post a signed correction on the pay-office board."],
	["privacy","Give the crew’s timekeeper a private copy. Keep the apprentice’s name off it."],
	["retain","Keep the papers at the Reading Room. Don’t send in a claim."]
]

static func record(game) -> Dictionary:
	if game.state.is_empty() or game.is_classic() or not game.Ninth.active(game): return {}
	return game.circuit_file(game.itinerary().get("color","")).get(KEY,{})

static func preserves_old_case(game) -> bool:
	var file: Dictionary = game.circuit_file()
	var legacy: Dictionary = file.get("witness_statements",{}).get("edwin",{})
	return not legacy.is_empty() or "edwin" in file.get("spoken_leads",[]) or "edwin" in file.get("work_contacts",[]) or file.get("journal_read",{}).has("witness/edwin") or file.get("champion_references",{}).has("edwin")

static func abandoned(game) -> bool:
	return game.progress(game.itinerary().color).get("journal_choices",{}).get("abandoned",{}).has(KEY)

static func can_open(game) -> bool:
	return game.Ninth.active(game) and game.story_available() and game.venue_reached(SITE) and not preserves_old_case(game) and record(game).is_empty()

static func can_report(game) -> bool:
	var file := record(game)
	return file.has("records") and file.has("delivery") and not file.has("filing") and not abandoned(game) and int(game.apartment().night) > int(file.ready_night)

static func at_reading_room(game) -> bool:
	var host: String = game.Town.host(game,"reading")
	return game.Town.host_present(game,"reading") and game.patron_available(host) and not game.Social.refuses(game,host) and not game.Household.distant(game,host) and game.NightRoster.busy(game,host,"town_reading").is_empty()

static func fallback(game) -> bool:
	return not game.patron_available(SERVER) or game.Social.refuses(game,SERVER) or not game.at_night_post(SERVER,SITE) or not game.NightRoster.busy(game,SERVER,SITE).is_empty()

static func at_mail(game) -> bool:
	return game.story_available() and game.venue().id == SITE and not game.match_in_progress() and not game.state.get("practice",false)

static func pending(game) -> bool:
	var file := record(game)
	return not file.is_empty() and not file.has("filing") and not abandoned(game)

static func records_available(game) -> bool:
	if not at_mail(game) or not pending(game): return false
	var file := record(game)
	return not file.has("records") or (not file.has("delivery") and fallback(game))

static func next_topic(game, actor: String) -> String:
	if not at_mail(game) or not pending(game) or game.Social.refuses(game,actor) or game.Household.distant(game,actor) or not game.patron_available(actor) or not game.at_night_post(actor,SITE): return ""
	var file := record(game)
	if actor == SERVER and not file.has("delivery") and not fallback(game): return ASK_LEO
	if actor == PURSER and file.has("records") and file.has("delivery") and not file.has("amendment"): return ASK_ARTHUR
	return ""

static func write(game, file: Dictionary) -> bool:
	var carrier: Dictionary = game.circuit_file()
	var previous: Dictionary = carrier.get(KEY,{})
	carrier[KEY] = file
	if game.save() == OK: return true
	if previous.is_empty(): carrier.erase(KEY)
	else: carrier[KEY] = previous
	game.capture_snapshot()
	return false

static func opening(game) -> String:
	return EDNA_OPENING if game.Town.host(game,"reading") != "Edwin Glass" else OPENING

static func begin(game) -> bool:
	if not can_open(game) or not at_reading_room(game): return false
	return write(game,{"opened":[game.Town.host(game,"reading"),opening(game)],"night":game.apartment().night})

static func collect_records(game) -> Array[String]:
	if not records_available(game): return []
	var file := record(game).duplicate(true)
	var copy: Array[String] = []
	if not file.has("records"):
		file.records = VOUCHERS
		file.instructions = OFFICE_ORDER
		file.certification = ORIGINAL_CERTIFICATION
		copy.assign([VOUCHERS,OFFICE_ORDER,ORIGINAL_CERTIFICATION])
	if not file.has("delivery") and fallback(game):
		file.delivery = ["Signed tray docket",OFFICE_COPY]
		copy.append(OFFICE_COPY)
	if file.has("delivery"): file.ready_night = game.apartment().night
	return copy if write(game,file) else []

static func ask(game, actor: String) -> String:
	var topic := next_topic(game,actor)
	if topic.is_empty(): return ""
	var file := record(game).duplicate(true)
	var line := ARTHUR if actor == PURSER else LEO if game.relationship_value(SERVER) >= 5 else LEO_GUARDED
	if actor == PURSER:
		file.amendment = line
	else:
		file.delivery = [SERVER,line]
		if file.has("records"): file.ready_night = game.apartment().night
	return line if write(game,file) else ""

static func submit(game, answers: Array, mode: String) -> String:
	if not can_report(game) or not at_reading_room(game) or answers.size() != ASSESSMENT.size() or not FILINGS.any(func(choice): return choice[0] == mode): return ""
	var file := record(game).duplicate(true)
	var accuracy := 0
	for i in ASSESSMENT.size():
		if not answers[i] is int or answers[i] < 0 or answers[i] >= ASSESSMENT[i][1].size(): return ""
		if answers[i] == ASSESSMENT[i][2]: accuracy += 1
	var home: Dictionary = game.apartment()
	var relationships: Dictionary = home.get("relationships",{}).duplicate(true)
	var mail: Dictionary = home.mail.duplicate(true)
	var wallet: Dictionary = game.progress(game.state.color)
	var credits: int = wallet.credits
	file.merge({"answers":answers.duplicate(),"filing":mode,"accuracy":accuracy,"closed_night":home.night,"bonus":game.credit_reward(accuracy * 2)},true)
	if mode == "retain":
		file.outcome = "The two vouchers stay together in the Reading Room. The crew’s timekeeper got no signed claim. The pay office left the quarter-hour deductions in place."
	elif accuracy != ASSESSMENT.size():
		file.outcome = "The claims clerk checked the two vouchers and the signed order against your account. They did not agree. No one was paid the missing quarter-hour."
		if mode == "notice" and answers[1] == 1:
			file.outcome += " The supervisor took Leo off the paid voucher round while the claim was disputed. His ordinary table work stayed on the rota."
			file.leo_blamed = true
			game.change_relationship(SERVER,-2)
		elif mode == "notice" and answers[1] == 0:
			file.outcome += " The apprentice lost his Saturday maintenance shift. The order he followed stayed locked in the supervisor’s drawer."
			game.change_relationship(str(file.opened[0]),-1)
	elif mode == "privacy":
		file.outcome = "The timekeeper used the numbered vouchers to reclaim the missing quarter-hour. The apprentice’s name stayed out of the office copy. The crew compared both clocks at the next pay run."
	else:
		file.outcome = "The pay office restored the crew’s missing quarter-hour and posted a correction naming the station supervisor. The apprentice’s name and address were left off the board. Edwin’s comparison clock now hangs on the pay-window side of the wall."
	if accuracy == ASSESSMENT.size() and mode != "retain": game.change_relationship(str(file.opened[0]),1)
	wallet.credits += int(file.bonus)
	game.Tide.note(game,"hour_under_glass_"+game.state.color,TITLE,file.outcome)
	if write(game,file): return file.outcome
	home.relationships = relationships
	home.mail = mail
	wallet.credits = credits
	game.capture_snapshot()
	return ""

static func brief(game) -> Dictionary:
	var file := record(game)
	var note := {"title":TITLE,"summary":str(file.opened[0])+" asked you to check why a quarter-hour was taken off the Night Mail porters’ pay.","objective":"","route":""}
	if file.has("filing"):
		note.summary += " " + str(file.outcome)
		return note
	if abandoned(game): return note
	if file.has("records"): note.summary += " Two joined vouchers record different times for the same unloading. You copied the signed clock order."
	var host: String = game.Town.host(game,"reading")
	if not file.has("records"):
		note.objective = "Visit the Night Mail and inspect the shift records by the service hatch on the venue floor."
	elif not file.has("delivery"):
		note.objective = "Ask Leo Birch what he delivered at the Night Mail. If he cannot talk, read the signed tray docket beside the shift records."
	elif not game.patron_available(host):
		note.objective = "Nobody is receiving claims at the Mariners’ Reading Room. Your notes are still here."
	elif game.Social.refuses(game,host) or game.Household.distant(game,host):
		note.objective = "%s won’t receive your report at present. The case remains open if they agree to speak to you again." % host
	elif not can_report(game):
		note.objective = "Rest, then take your account to %s at the Mariners’ Reading Room on their next shift." % host
	elif not at_reading_room(game):
		var day: String = game.NightRoster.next_chat_day(game,host,"town_reading")
		note.objective = "Nobody can hear the report at the Mariners’ Reading Room tonight." if day.is_empty() else "Bring your findings to %s at the Mariners’ Reading Room on %s." % [host,day]
	else:
		note.objective = "Take your findings to %s at the Mariners’ Reading Room. You can first show Arthur Beck the joined vouchers at the Night Mail if you want his account." % host
	note.route = "The Night Mail opens %s. The Mariners’ Reading Room opens %s." % [game.Week.hours(SITE),game.Town.hours("reading")]
	return note

static func notes(game) -> Array:
	var file := record(game)
	var entries := [[str(file.opened[0])+" · Mariners’ Reading Room",file.opened[1]]]
	if file.has("records"):
		entries.append(["Joined vouchers · Night Mail service hatch",file.records])
		entries.append(["Supervisor’s written instruction · Service hatch",file.instructions])
		if file.has("certification"): entries.append(["Arthur Beck · Original certification",file.certification])
	if file.has("delivery"): entries.append([str(file.delivery[0])+" · Night Mail",file.delivery[1]])
	if file.has("amendment"): entries.append(["Arthur Beck · Later account",file.amendment])
	if file.has("filing"):
		var reported := PackedStringArray()
		for i in ASSESSMENT.size(): reported.append(ASSESSMENT[i][1][file.answers[i]])
		for choice in FILINGS:
			if file.filing == choice[0]: reported.append(choice[1])
		entries.append(["What you reported","\n".join(reported)])
		entries.append(["Outcome",file.outcome])
	return entries
