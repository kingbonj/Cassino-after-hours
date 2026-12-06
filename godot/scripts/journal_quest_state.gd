extends RefCounted

const Brief = preload("res://scripts/journal_thread_brief.gd")
const OriginWork = preload("res://scripts/origin_work.gd")

# Store journal choices with this career's records, outside the current deal snapshot.
static func book(game) -> Dictionary:
	var route: Dictionary = game.itinerary()
	if not route.has("color") or game.is_classic(): return {}
	return game.progress(route.color).get_or_add("journal_choices",{})

static func restart_circuit(collection: Dictionary) -> void:
	var previous: Dictionary = collection.get("journal_choices",{})
	var files: Dictionary = collection.get("circuit_file",{})
	var carried := {}
	# A replay keeps these case files. Their closures must travel with them.
	for section in ["abandoned","archive"]:
		var entries: Dictionary = previous.get(section,{})
		for key: String in entries:
			if key.begins_with(LocalInvestigations.PREFIX) and files.has(key):
				carried.get_or_add(section,{})[key] = entries[key]
	if carried.is_empty(): collection.erase("journal_choices")
	else: collection.journal_choices = carried

static func save_choices(game) -> Error:
	if game.friendly_match() or game.state.get("practice",false): return game.persist_profile()
	return game.save()

static func heard_only(game,key: String) -> bool:
	if LocalInvestigations.owns_key(key): return LocalInvestigations.heard_only(game,key.trim_prefix(LocalInvestigations.PREFIX))
	if key == "cutting_shed": return game.Ninth.shed_offer(game).get("stage","") in ["heard","declined"]
	if key == "ash_candidate" and game.Ninth.active(game):
		return not game.Ninth.record(game).has("ash") and not game.Ninth.ash_meeting_booked(game) and game.Ninth.Knowledge.ash_tip(game).is_empty()
	if LOCAL_THREADS.has(key):
		var kind: String = LOCAL_THREADS[key]
		var request: Dictionary = game.Requests.local_record(game,kind)
		return not request.has(game.Requests.LOCAL_OFFERS[kind].milestone) and request.get("offer_reply","") != "accepted"
	if key.begins_with("witness/"):
		return game.statements.record(game,key.trim_prefix("witness/")).get("offer","") in ["offered","declined"]
	return false

static func active(game) -> String:
	var key: String = book(game).get("active","")
	if key.begins_with("variant_") and not game.Evenings.booked(game,key.trim_prefix("variant_")): return ""
	return "" if heard_only(game,key) else key

static func abandoned(game,key: String) -> bool:
	if key == "origin_work":
		var assignment := OriginWork.assignment(game)
		return not assignment.is_empty() and game.apartment().get("relationships",{}).get(assignment[0],{}).has("work_withdrawn")
	if key == "sail_loft": return game.SailLoft.book(game).get("stage","") == "withdrawn"
	if key == "mercy_ann": return game.Week.wharf_record(game).get("withdrawn",false)
	if key == "band_receipts": return game.staff.ledger(game).get("band_withdrawn",false)
	if key == "widows_light": return game.Tide.book(game).get("light_withdrawn",false)
	if game.Town.sites.has(key): return game.Town.record(game,key).get("stage",0) == -1
	if LOCAL_THREADS.has(key): return game.Requests.local_record(game,LOCAL_THREADS[key]).get("request_closed","") == "abandoned"
	if key.begins_with("friendly/"): return game.private_games.calls(game).get(key.trim_prefix("friendly/"),"") == "abandoned"
	if key.begins_with("variant_"):
		return game.apartment().get("declined_variants",{}).has(key.trim_prefix("variant_"))
	if key.begins_with("witness/"):
		return game.statements.record(game,key.trim_prefix("witness/")).get("offer","") == "abandoned" or book(game).get("abandoned",{}).has(key)
	var previously_dropped: bool = book(game).get("abandoned",{}).has(key)
	# The same patron may offer a new commission at a later fixture.
	if previously_dropped and key.begins_with("request/") and not pending_request(game,key).is_empty(): return false
	return previously_dropped

static func track(game,key: String) -> bool:
	if not game.itinerary().has("color") or game.is_classic(): return false
	if key != "" and (abandoned(game,key) or heard_only(game,key)): return false
	if key.begins_with("variant_") and not game.Evenings.booked(game,key.trim_prefix("variant_")): return false
	var choices := book(game)
	var previous := active(game)
	choices.active = key
	if save_choices(game) == OK: return true
	choices.active = previous
	game.capture_snapshot()
	return false

static func request_key(game,entry: Dictionary) -> String:
	match entry.kind:
		"mae": return "night_mail"
		"leon": return "blue_note"
		"marnie": return "railway_pass"
		"carbon": return "witness/vane"
		"visitor":
			if entry.record.has("lead"):
				return "appointment/%s/%s" % [entry.record.lead,game.state.level]
	return "request/"+str(entry.get("key",entry.subject))

static func pending_request(game,key: String) -> Dictionary:
	for entry in game.Requests.entries(game):
		if entry.kind != "carbon" and request_key(game,entry) == key: return entry
	return {}

static func appointment(game,key: String) -> Dictionary:
	for lead in game.social_log().get("leads",[]):
		if "appointment/%s/%s" % [lead.id,lead.level] == key: return lead
	return {}

static func commission(game,key: String) -> Dictionary:
	for job in game.progress(game.state.color).visitors.quests:
		if "commission/%s/%d" % [job.id,job.level] == key: return job
	return {}

const LOCAL_THREADS := {"railway_pass":"marnie","blue_note":"leon","night_mail":"mae"}

const CrateInvestigation = preload("res://scripts/cellar_investigation.gd")
const WashTicket = preload("res://scripts/wash_ticket.gd")
const ClockCase = preload("res://scripts/clock_investigation.gd")
const Ringside = preload("res://scripts/ringside_investigation.gd")
const LocalInvestigations = preload("res://scripts/local_investigations.gd")

static func can_abandon(game,key: String) -> bool:
	if key.is_empty() or abandoned(game,key): return false
	if key == "origin_work":
		var work := OriginWork.journal(game)
		return not work.is_empty() and not work.has("archived_status")
	if LocalInvestigations.owns_key(key): return LocalInvestigations.pending(game,key.trim_prefix(LocalInvestigations.PREFIX))
	if key == CrateInvestigation.KEY:
		return CrateInvestigation.record(game).get("stage","") in ["ida_first","rose","ida_return","milo_return","report"]
	if key == WashTicket.KEY:
		var wash := WashTicket.record(game)
		return not wash.is_empty() and not wash.has("finding")
	if key == ClockCase.KEY: return ClockCase.pending(game)
	if key == Ringside.KEY:
		var bout := Ringside.record(game)
		return not bout.is_empty() and not bout.has("outcome")
	if game.Town.sites.has(key):
		return game.Town.record(game,key).get("stage",0) in [1,2]
	if key == "sail_loft": return game.SailLoft.can_visit(game)
	if key == "mercy_ann":
		var quay: Dictionary = game.Week.wharf_record(game)
		return quay.has("ledger") and not quay.has("resolved")
	if key == "band_receipts": return game.staff.ledger(game).has("band_stops") and not game.profile.get("band_voucher_paid",false)
	if key == "widows_light": return game.Ninth.record(game).get("town",{}).has("light") and not game.Tide.book(game).has("widows_light")
	if key == "receiver_bulletin":
		var plot: Dictionary = game.Ninth.record(game)
		return plot.has("receiver_due") and not plot.has("receiver_returned")
	if key == "ward_patient":
		var plot: Dictionary = game.Ninth.record(game)
		return plot.has("ward_visit") and not plot.get("town",{}).has("ward")
	if key in ["cellar_bus","cellar_stool"]: return game.CellarLife.record(game,key.trim_prefix("cellar_")).get("stage","") == "asked"
	if key == "cellar_supper":
		var dinner: Dictionary = game.CellarLife.supper(game)
		return dinner.has("due") and not dinner.has("choice")
	if key == "cellar_tea":
		var tea: Dictionary = game.CellarLife.tea(game)
		return tea.has("date_night") and not tea.has("date")
	if key == "nell_pier": return game.CellarLife.record(game,"pier").get("stage","") == "invited"
	if key == "cutting_shed": return game.Ninth.shed_offer(game).get("stage","") == "accepted"
	if key == "last_carriage":
		return game.Ninth.LastCarriage.book(game).get("stage","") in ["offered","accepted"]
	if LOCAL_THREADS.has(key):
		var local: Dictionary = game.Requests.local_record(game,LOCAL_THREADS[key])
		if local.has("request_closed"): return false
		if key == "night_mail": return (local.get("offer_heard",false) or local.has("route")) and not local.has("choice")
		return (local.get("offer_heard",false) or local.has("route")) and not local.has(game.Requests.LOCAL_OFFERS[LOCAL_THREADS[key]].milestone)
	if key.begins_with("variant_"):
		var name := key.trim_prefix("variant_")
		var home: Dictionary = game.apartment()
		return game.Evenings.INVITES.has(name) and home.read.has(key) and not home.get("variant_wins",{}).has(name) and game.state.get("visitor_duel",{}).get("variant","") != name
	if key.begins_with("witness/"):
		var id := key.trim_prefix("witness/")
		if not game.statements.cases.has(id): return false
		if game.statements.record(game,id).get("commission","") == "carrying": return game.circuit_file().get("courier","") == id
		if game.statements.can_refer(game,id): return true
		return game.statements.case_status(game,id) in ["discovered","offered","accepted","declined","in_progress"] and not game.statements.record(game,id).has("commission")
	if key.begins_with("appointment/"): return appointment(game,key).get("status","") == "pending"
	if key.begins_with("commission/"):
		var job := commission(game,key)
		return not job.is_empty() and not job.done
	if key.begins_with("challenge/"):
		var event: Dictionary = game.progress(game.state.color).events.get(key.trim_prefix("challenge/"),{})
		return event.get("status","") == "quest" and event.get("stake",0) == 0
	if key.begins_with("friendly/"):
		var who := key.trim_prefix("friendly/")
		return game.private_games.calls(game).get(who,"") in ["waiting","invited"] and not game.profile.get("private_prizes",{}).has(who) and not game.state.has("visitor_duel")
	return not pending_request(game,key).is_empty()

static func restore_archived(game,threads: Dictionary) -> void:
	var archive: Dictionary = book(game).get("archive",{})
	for key: String in archive:
		if not abandoned(game,key): continue
		var stored: Dictionary = archive[key]
		var item: Dictionary = threads.get_or_add(key,{"title":stored.title,"parts":[],"requests":[]})
		item.archived_summary = stored.summary
		item.archived_notes = stored.notes

static func archive_entry(game,key: String,thread: Dictionary) -> Dictionary:
	if thread.is_empty() and key.begins_with("witness/"):
		var id := key.trim_prefix("witness/")
		thread = {"title":game.statements.cases[id].title,"witness":id,"parts":[],"requests":[]}
	if thread.is_empty() and key.begins_with("variant_"):
		thread = {"title":game.apartment().mail[key][0]}
	if thread.is_empty(): return {}
	var summary: String = Brief.describe(game,key,thread).summary
	var notes: Array = Brief.case_notes(game,key,thread)
	if notes.is_empty() and summary != "": notes.append(["How it began",summary])
	var closure := "You withdrew from this quest."
	if key == "origin_work": closure = "You left the matter with %s and chose not to ask for a report." % OriginWork.assignment(game)[0]
	if key == WashTicket.KEY: closure = "You left the records with Ruth and gave up filing a correction."
	if key == ClockCase.KEY: closure = "You left the records at the Reading Room. The porters received no correction."
	if key == Ringside.KEY: closure = "You left Ida and the novice to contest the doctor’s fee on their own."
	if key.begins_with("witness/") and game.statements.record(game,key.trim_prefix("witness/")).get("commission","") == "carrying":
		closure = "You returned the exhibit and gave up the delivery."
	elif key.begins_with("variant_") or key == "sail_loft": closure = "You declined the invitation."
	elif key.begins_with("appointment/") or key.begins_with("friendly/") or key in ["cellar_tea","nell_pier","last_carriage"]: closure = "You called off the meeting."
	elif key == "mercy_ann": closure = "You returned the paybook to the tide clerk."
	notes.append(["Night %d · Your decision" % game.apartment().night,closure])
	return {"title":str(thread.title),"summary":summary,"notes":notes}

static func abandon(game,key: String,thread: Dictionary = {}) -> bool:
	if not can_abandon(game,key): return false
	var entry := archive_entry(game,key,thread)
	var choices := book(game)
	var archive: Dictionary = choices.get_or_add("archive",{})
	var old_entry: Dictionary = archive.get(key,{})
	if not entry.is_empty(): archive[key] = entry
	var previous := active(game)
	if previous == key: choices.erase("active")
	var dropped: Dictionary = choices.get_or_add("abandoned",{})
	var already_recorded := dropped.has(key)
	dropped[key] = true
	var saved := false
	var owner: Dictionary = {}
	var field := ""
	var value: Variant = true
	if key == CrateInvestigation.KEY:
		owner = CrateInvestigation.record(game)
		field = "stage"
		value = "abandoned"
	elif key in [WashTicket.KEY,Ringside.KEY,ClockCase.KEY] or LocalInvestigations.owns_key(key):
		saved = save_choices(game) == OK
	elif key == "origin_work":
		owner = game.apartment().relationships[OriginWork.assignment(game)[0]]
		field = "work_withdrawn"
		value = game.apartment().night
	elif game.Town.sites.has(key):
		owner = game.Town.record(game,key)
		field = "stage"
		value = -1
	elif LOCAL_THREADS.has(key):
		owner = game.Requests.local_record(game,LOCAL_THREADS[key])
		field = "request_closed"
		value = "abandoned"
	elif key in ["sail_loft","mercy_ann","band_receipts","widows_light","ward_patient","receiver_bulletin"]:
		match key:
			"sail_loft": owner = game.SailLoft.book(game)
			"mercy_ann": owner = game.Week.wharf_record(game)
			"band_receipts": owner = game.staff.ledger(game)
			"widows_light": owner = game.Tide.book(game)
			"ward_patient","receiver_bulletin": owner = game.Ninth.record(game)
		field = {"sail_loft":"stage","mercy_ann":"withdrawn","band_receipts":"band_withdrawn","widows_light":"light_withdrawn","ward_patient":"ward_withdrawn","receiver_bulletin":"receiver_withdrawn"}[key]
		value = "withdrawn" if key == "sail_loft" else true
	elif key in ["cellar_bus","cellar_stool","cellar_supper","cellar_tea","nell_pier","cutting_shed"]:
		match key:
			"cellar_bus","cellar_stool": owner = game.CellarLife.record(game,key.trim_prefix("cellar_"))
			"cellar_supper": owner = game.CellarLife.supper(game)
			"cellar_tea": owner = game.CellarLife.tea(game)
			"nell_pier": owner = game.CellarLife.record(game,"pier")
			"cutting_shed": owner = game.Ninth.shed_offer(game)
		field = {"cellar_supper":"withdrawn","cellar_tea":"date"}.get(key,"stage")
		value = "withdrawn"
	elif key == "last_carriage":
		var quest: Dictionary = game.Ninth.LastCarriage.book(game)
		var before_quest := quest.duplicate(true)
		var mail: Dictionary = game.apartment().mail
		var result_key := "ninth_last_carriage_result_"+str(game.state.color)
		game.Ninth.LastCarriage.finalize(game,"withdrawn")
		saved = save_choices(game) == OK
		if not saved:
			quest.clear()
			quest.merge(before_quest)
			mail.erase(result_key)
	elif key.begins_with("variant_"):
		owner = game.apartment().get_or_add("declined_variants",{})
		field = key.trim_prefix("variant_")
	elif key.begins_with("witness/"):
		var id := key.trim_prefix("witness/")
		if game.statements.record(game,id).get("commission","") == "carrying":
			saved = game.statements.return_exhibit(game,id)
		elif game.statements.can_refer(game,id):
			saved = game.statements.decide_referral(game,id,false)
		else:
			saved = game.statements.set_interview_offer(game,id,"abandoned")
	elif key.begins_with("appointment/"):
		var lead := appointment(game,key)
		var event: Dictionary = game.social_log().get("tables",{}).get(str(lead.level),{}).get("event",{})
		var matching: bool = event.get("lead","") == lead.id and event.get("status","") == "pending"
		if matching:
			event.status = "ignored"
			event.outcome = "You called off the appointment."
		lead.status = "declined"
		saved = save_choices(game) == OK
		if not saved:
			lead.status = "pending"
			if matching:
				event.status = "pending"
				event.erase("outcome")
	elif key.begins_with("commission/"):
		owner = commission(game,key)
		field = "abandoned"
	elif key.begins_with("challenge/"):
		owner = game.progress(game.state.color).events[key.trim_prefix("challenge/")]
		field = "status"
		value = "abandoned"
	elif key.begins_with("friendly/"):
		owner = game.private_games.calls(game)
		field = key.trim_prefix("friendly/")
		value = "abandoned"
	else:
		saved = game.Requests.dismiss(game,pending_request(game,key))
	if field != "":
		var had := owner.has(field)
		var before: Variant = owner.get(field)
		owner[field] = value
		saved = save_choices(game) == OK
		if not saved:
			if had: owner[field] = before
			else: owner.erase(field)
	if not saved:
		if not already_recorded: dropped.erase(key)
		if old_entry.is_empty(): archive.erase(key)
		else: archive[key] = old_entry
		choices.active = previous
		game.capture_snapshot()
	return saved
