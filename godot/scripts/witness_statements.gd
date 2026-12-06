extends RefCounted

const Reckonings = preload("res://scripts/witness_reckonings.gd")
const Circuit = preload("res://scripts/circuit_inquiry.gd")
const WashTicket = preload("res://scripts/wash_ticket.gd")
const Ringside = preload("res://scripts/ringside_investigation.gd")
const LocalInvestigations = preload("res://scripts/local_investigations.gd")
var cases: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/witness_statements.json"))

var knowledge: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/witness_knowledge.json"))
var trades: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/witness_trades.json"))

const ORIGIN_METHOD = {
	"returning":"I add payroll columns two ways before I sign them. Give me the working copy.",
	"traveller":"I can run the stops in delivery order and check where the handover fits.",
	"searching":"I index missing people under the name they give. Let me check who actually signed.",
	"pianist":"Play it through once. I can take down the count underneath the melody.",
	"printer":"Give me the impression. I can read the marks the ink missed.",
	"nurse":"I know how to keep a patient's particulars off an equipment return. Let me take the copy.",
	"diver":"I've worked below the waterline. Show me which mark was made before the load shifted.",
	"tailor":"Turn it inside out. I can take the seam marks down without cutting the lining.",
	"actuary":"Let me reconcile the liability with the debit before we call it paid.",
	"bookie":"I can settle a disputed slip from the original terms. Let's reconstruct the transaction.",
	"archivist":"Keep it in its mount. I can record the layers in the order they were put down.",
	"fitter":"Show me the worn part beside its replacement. I'll take the measurements myself."
}
const PERSONAL_OPENINGS := {
	"vane":{"question":"Are you entering under your own name?","answer":"I thought I had. Father gave me a pencil and turned the guarantee round for me to sign. I never saw what he wrote above my name. I’ve asked the scorer for the sheet underneath. Will you read it with me?"},
	"ruth_dyer":{"question":"Is the laundry still taking in Palace work?","answer":"They held our licence over a bundle of blue linen. Said it came out of our wash that colour. I kept the ticket from the day the carrier brought it in. If we can put a date to that stain, I can get the girls back to work."},
	"palace_clerk":{"question":"Why have you set that wristband aside?","answer":"Number fourteen. I only issued it once. Now I’ve two signed accounts and both men say they wore it. Tomorrow my supervisor will count them as two witnesses. Could you go through the issue book with me before I hand it over?"}
}

const GUEST_LEADS = {
	"agnes":["tesla","0","Tesla's comparison of the generator and pump beats"],
	"maris":["lovecraft","3","Lovecraft spotted an extra window between two accounts of the same house. Check the background of the parlour photograph."],
	"rook":["jeanette","1","Jeanette showed how a change of seats changes who the room thinks has authority. Try the coat on a second actor."],
	"lev":["therese","3","Therese identified two signatures by the curl of a J. Compare the handwriting on the two accounts."]
}

func shares_method(game, id: String) -> bool:
	var persona: String = game.persona_id()
	if persona != "":
		return persona != id and trades.has(persona) and trades[persona].origin == trades[id].origin
	return game.backstories.journal(game.profile).origin == trades[id].origin

func staff_source(game, id: String) -> String:
	for site in game.circuit_file().get("service_accounts",{}):
		if game.circuit_file().service_accounts[site] == "signed" and game.staff.accounts[site].witness == id:
			var staff: Dictionary = game.staff.roster[site]
			return "%s and %s signed the working copy." % [staff.bar,staff.server]
	return ""

func can_help(game, id: String) -> bool:
	var person: Dictionary = game.circuit_file().people.get(witness_name(game,id),{})
	return person.get("status","alive") == "alive" and game.Company.present(game,id)

func trade_source(game, id: String) -> String:
	if not available(game,id) or game.state.get("practice",false) or not can_help(game,id): return ""
	if id == "len" and not game.Ninth.active(game) and game.inquiry().get("8","") != "station": return ""
	var file := record(game,id)
	if awaiting_first_statement(game,file) or file.has("ending") or file.has("trade") or file.get("offer","") == "abandoned": return ""
	if shares_method(game,id):
		if game.persona_id() != "":
			return "Your experience in your own case, “%s”, gives you a comparison for this one." % cases[game.persona_id()].title
		return ORIGIN_METHOD[trades[id].origin]
	var reference: String = game.circuit_file().get("champion_references", {}).get(id, "")
	if reference != "": return reference
	var staff := staff_source(game,id)
	if staff != "": return staff
	if GUEST_LEADS.has(id):
		var lead: Array = GUEST_LEADS[id]
		var guests: Dictionary = game.apartment().get("engagements",{})
		if guests.get("wins",{}).has(lead[0]) and guests.get("topics",{}).get(lead[0],{}).has(lead[1]):
			return lead[2]
	if id in game.circuit_file().get("work_contacts",[]): return "You agreed to hear this account between hands at the table."
	if game.backstories.heard(game.profile,id).size() >= 2: return "You know one another well enough to ask how the work was done."
	if file.get("history",[]).size() >= 2: return "You have heard the first exchange. Ask the witness to reconstruct it."
	return ""

func file_work(game, id: String, custody: String) -> bool:
	var source := trade_source(game,id)
	if source.is_empty() or custody not in ["sealed","open","expert"]: return false
	if custody == "expert" and not shares_method(game,id): return false
	var files: Dictionary = game.circuit_file().get_or_add("witness_statements",{})
	var existed := files.has(id)
	var file: Dictionary = files.get_or_add(id,{"history":[],"support":0,"exposure":0})
	var previous := file.duplicate(true)
	var person: Dictionary = game.circuit_person(witness_name(game,id))
	var prior_person := person.duplicate(true)
	var agreed: bool = custody == trades[id].terms or custody == "expert"
	file.trade = {"custody":custody,"agreed":agreed,"source":source,"after_exchange":file.get("history",[]).size()}
	if custody in ["open","expert"]: file.proof = true
	if agreed:
		file.support += 1
		person.trust = mini(10,person.trust+1)
	else:
		file.exposure += 1
		person.suspicion = mini(10,person.suspicion+1)
	if game.save() == OK: return true
	if existed: files[id] = previous
	else: files.erase(id)
	person.merge(prior_person,true)
	return false

func working_result(id: String, file: Dictionary) -> String:
	if file.trade.custody == "expert": return str(trades[id].change) + " You sign the technical opinion yourself. The clerk requires a separate courier for this exhibit."
	if file.trade.agreed: return trades[id].change
	return trades[id].refusal

func hearing_work(game, ending: String) -> String:
	var files: Dictionary = game.circuit_file().get("witness_statements",{})
	var preferred := "sealed" if ending in ["leave","sign"] else "open"
	for custody in [preferred, "expert", "open" if preferred == "sealed" else "sealed"]:
		for id in files:
			var work: Dictionary = files[id].get("trade",{})
			if work.get("custody","") != custody: continue
			if custody == "expert": return "The clerk reads your signed technical report beside the witness’s own account. " + str(trades[id].change)
			if not work.agreed: return "The clerk reads back the minutes of the filing. " + str(trades[id].refusal)
			return ("A signed account is read from the public rail. " if custody == "open" else "After the hearing, a sealed account goes back to its owners. ") + str(trades[id].change)
	return ""

func record(game, id: String) -> Dictionary:
	return game.circuit_file().get("witness_statements", {}).get(id, {})

func case_status(game, id: String) -> String:
	if not cases.has(id) or not has_lead(game,id): return "undiscovered"
	var file := record(game,id)
	match file.get("commission",""):
		"delivered": return "completed" if file.get("receipt_reported",false) else "awaiting_report"
		"carrying": return "in_progress"
	if file.get("offer","") == "abandoned": return "abandoned"
	if file.has("ending"):
		match file.ending:
			"backed":
				return "objective_completed" if can_refer(game,id) else "completed"
			"exposed":
				var history: Array = file.get("history",[])
				return "failed" if not history.is_empty() and history.back().option != "expose" else "completed"
			_: return "completed"
	if not available(game,id): return "unavailable"
	if not file.get("history",[]).is_empty(): return "in_progress"
	return file.get("offer","discovered")

func set_interview_offer(game, id: String, decision: String) -> bool:
	if not available(game,id) or not has_lead(game,id): return false
	var status := case_status(game,id)
	match decision:
		"offered":
			if status != "discovered": return false
		"accepted", "declined":
			if status not in ["discovered","offered","declined"] or status == decision: return false
		"abandoned":
			if status not in ["discovered","offered","declined","accepted","in_progress"] or record(game,id).has("commission"): return false
		_:
			return false
	var files: Dictionary = game.circuit_file().get_or_add("witness_statements",{})
	var previous := record(game,id)
	var updated := previous.duplicate(true)
	updated.offer = decision
	if decision == "accepted": updated.accepted_night = int(game.apartment().night)
	updated.get_or_add("history",[])
	updated.get_or_add("exposure",0)
	updated.get_or_add("support",0)
	files[id] = updated
	if game.save() == OK: return true
	if previous.is_empty():
		files.erase(id)
	else:
		files[id] = previous
	game.capture_snapshot()
	return false

func decide_interview_offer(game, id: String, accept: bool) -> bool:
	return set_interview_offer(game,id,"accepted" if accept else "declined")

func opening_level(game, district: int) -> int:
	for level in range(1, 13):
		if Circuit.district(game.venue_at(level).id) == district:
			return level
	return 12

func available(game, id: String, include_paused := false) -> bool:
	if LocalInvestigations.replaces_legacy(game,id): return false
	if id == "ruth_dyer" and WashTicket.current(game): return false
	if id == "juno" and game.Ninth.WardCase.replaces_old_file(game): return false
	if id == "ida" and Ringside.replaces_old_file(game): return false
	return cases.has(id) and game.circuit_access(cases[id].district,include_paused)

func learned(game, source: String) -> bool:
	match source:
		"tally": return game.inquiry().get("tally_transfer_learned",false)
		"reflection": return game.knows_winter_reflection()
		"chair", "carbon":
			var puzzle := "the_ninth_chair" if source == "chair" else "two_addresses"
			return game.profile.get("score_puzzles",{}).get(puzzle,{}).get("solved",false)
	return false

func knows_case(game, id: String) -> bool:
	if not available(game,id) or not learned(game,knowledge[id].source): return false
	var file := record(game,id)
	return file.has("trade") or not file.get("history",[]).is_empty() or has_corroboration(game,id) or not trade_source(game,id).is_empty() or game.circuit_file().get("guided_addresses",[]).has(cases[id].aftermath_venue)

func awaiting_first_statement(game, file: Dictionary) -> bool:
	return file.get("offer","") == "accepted" and file.get("history",[]).is_empty() and int(file.get("accepted_night",-1)) >= int(game.apartment().night)

func next_scene(game, id: String, include_paused := false) -> Dictionary:
	if not available(game,id,include_paused):
		return {}
	var arc: Dictionary = cases[id]
	var file := record(game, id)
	if file.get("offer","") == "abandoned": return {}
	if awaiting_first_statement(game,file):
		var lead := "%s will have the first account ready tomorrow evening. Rest at home, then read “%s” at the apartment desk." % [witness_name(game,id),arc.title]
		return {"wait":0,"later_night":true,"lead":lead}
	var history: Array = file.get("history", [])
	var step := history.size()
	if step >= arc.episodes.size() * 2:
		return {}
	var pair := floori(step / 2.0)
	var required := mini(12, opening_level(game, arc.district) + pair)
	var due := int(history.back().get("night",-1))+1 if step > 0 and step % 2 == 0 else 0
	var later_night: bool = game.apartment().night < due
	var route: Dictionary = game.itinerary() if include_paused else game.state
	var later_table: bool = maxi(route.level,game.progress(route.color).cleared + 1) < required
	if later_night or later_table:
		var when := "After resting at the apartment" if later_night else "At campaign table %d" % required
		if later_night and later_table: when += ", once you reach campaign table %d" % required
		var lead := "%s %s, open “%s” under Journal → Threads at the apartment desk for %s’s next statement." % [arc.episodes[pair].get("lead",arc.request),when,arc.title,witness_name(game,id)]
		return {"wait":required,"later_night":later_night,"lead":lead}
	var beat: Dictionary = arc.episodes[pair]
	var follow := step % 2 == 1
	var prompt: String = history.back().reaction if follow else beat.prompt
	var plain: String = beat.followup if follow else beat.reply
	var coloured: Dictionary = beat.followup_special if follow else beat.special
	var choices := [{"id":"reply", "skill":"Standard", "line":plain}]
	if qualifies(game, id, coloured.skill):
		choices.append({"id":"special", "skill":coloured.skill, "line":coloured.line})
	if not follow and coloured.skill == "Forbidden knowledge" and game.profile.get("score_puzzles", {}).get("two_addresses", {}).get("solved", false):
		choices.append({"id":"carbon", "skill":"Forbidden knowledge", "line":"Quinn separated the account slips. Put a dry sheet between these two surfaces and watch which address gets wet."})
	if knows_case(game,id):
		var line: String = knowledge[id].line
		if file.has("demonstration"):
			var instruction: String = beat.followup if follow else beat.reply
			line = ("Sealed copy · " if follow else "Public copy · ") + instruction
		var against_terms: bool = file.has("demonstration") and trades[id].terms != ("sealed" if follow else "open")
		choices.append({"id":"compare","skill":"Forbidden knowledge","line":line,"margin":-1 if against_terms else 1})
	if not follow and beat.has("threat") and qualifies(game,id,"Intimidation"):
		choices.append({"id":"pressure", "skill":"Intimidation", "line":beat.threat})
	if coloured.skill == "Accusation":
		choices.append({"id":"allege", "skill":"Standard", "line":"I think the account is false. I’ll put my name to that suspicion."})
	var last: bool = step == arc.episodes.size() * 2 - 1
	if follow:
		choices.append({"id":"file", "skill":"Standard", "line":arc.seal if last else "Leave this entry as it stands."})
	if last:
		choices.append({"id":"expose", "skill":"Standard", "line":arc.expose})
	# Earlier testimony is critical only when the available replies fall on opposite
	# sides of the last possible path to a backed statement.
	var critical := last
	if not last:
		var remaining: int = arc.episodes.size() * 2 - step - 1
		var best_margin := int(file.get("support",0)) - int(file.get("exposure",0)) + remaining
		var reachable := choices.filter(func(option): return best_margin + support_margin(option) >= 0).size()
		critical = reachable > 0 and reachable < choices.size()
	return {"critical":critical, "id":id + "/" + beat.id + ("/return" if follow else "/opening"), "prompt":prompt,
		"options":choices, "beat":beat, "follow":follow, "last":last, "step":step}

func support_margin(option: Dictionary) -> int:
	if option.has("margin"): return option.margin
	if option.id == "allege": return -2
	if option.id == "expose" or option.skill in ["Accusation","Intimidation"]: return -1
	return 0 if option.id == "file" else 1

func has_corroboration(game, id: String) -> bool:
	return not corroborating_source(game,id).is_empty()

func corroborating_source(game, id: String) -> String:
	const Talks = preload("res://scripts/evening_conversations.gd")
	var file: Dictionary = game.circuit_file()
	var meeting: Dictionary = file.get("reckonings",{}).get(id,{})
	if meeting.get("pick",-1) == 0 and Reckonings.SCENES.has(meeting.get("scene","")):
		return Reckonings.SCENES[meeting.scene][3]
	if id == "ellis" and game.apartment().get("lantern_door_receipt",false): return game.lantern_door_result()
	for guest in file.get("guest_comparisons",{}):
		if file.guest_comparisons[guest] == id: return game.guests.COMPARISONS[guest][4]
	for level in file.get("evidence_questions",{}):
		if file.evidence_questions[level] == id: return game.Narrative.EVIDENCE_QUESTIONS[int(level)][3]
	for district in file.get("interview_exhibits",{}):
		if file.interview_exhibits[district] == id: return Circuit.INTERVIEW_EXHIBITS[int(district)][2]
	for event in file.get("guide_talks",{}):
		var path: Array = file.guide_talks[event]
		if path.size() == 3 and path[2] == 2 and Talks.EXHIBITS[event][1] == id:
			return Talks.EXHIBITS[event][3][2]
	return ""

func qualifies(game, id: String, skill: String) -> bool:
	var witness: String = witness_name(game, id)
	var person: Dictionary = game.circuit_person(witness)
	if skill in ["Charm","Persuasion","Intimidation"] and not can_help(game,id):
		return false
	match skill:
		"Charm": return game.relationship_value(witness) >= 7 or person.trust > 0 or game.progress(game.state.color).visitors.bonds.get(id, {}).get("regard", 0) > 0
		"Persuasion": return person.suspicion <= person.trust + 1 or person.respect >= 2
		"Insight": return person.respect > 0 or game.progress(game.state.color).cleared > 0
		"Accusation": return record(game, id).get("proof", false) or has_corroboration(game,id)
		"Forbidden knowledge": return game.inquiry().get("tally_transfer_learned", false)
		"Intimidation": return true
	return false

func resolve(game, id: String, scene_id: String, option_id: String) -> bool:
	if record(game,id).get("offer","") in ["offered","declined","abandoned"]: return false
	var scene := next_scene(game, id)
	if scene.get("id", "") != scene_id or not scene.has("options"):
		return false
	var valid: Array = scene.options.filter(func(o): return o.id == option_id)
	if valid.is_empty():
		return false
	var cases_file: Dictionary = game.circuit_file().get_or_add("witness_statements", {})
	var existed := cases_file.has(id)
	var before: Dictionary = cases_file.get(id, {}).duplicate(true)
	var file: Dictionary = cases_file.get_or_add(id, {"history":[], "exposure":0, "support":0})
	var person: Dictionary = game.circuit_person(witness_name(game, id))
	var previous_person := person.duplicate(true)
	var patient := "Alf" if id == "juno" else "Rose" if id == "vera" else ""
	var people: Dictionary = game.circuit_file().people
	var previous_patient: Dictionary = people.get(patient, {}).duplicate(true)
	var option: Dictionary = valid[0]
	var reaction := ""
	var skill: String = option.skill
	var margin := support_margin(option)
	if margin < 0:
		file.exposure -= margin
		person.suspicion = mini(10, person.suspicion + 1)
		if option_id == "allege" and skill != "Intimidation":
			person.trust = maxi(-10, person.trust - 1)
	elif margin > 0:
		file.support += margin
		if skill == "Charm" or option_id == "reply":
			person.trust = mini(10, person.trust + 1)
	if skill == "Intimidation":
		person.trust = maxi(-10, person.trust - 1)
	if skill in ["Insight", "Accusation", "Forbidden knowledge"] or option_id == "reply":
		person.respect = mini(10, person.respect + 1)
	if (scene.step == 2 and option_id == "reply") or (scene.step == 0 and skill == "Insight" and option_id == "special"):
		file.proof = true
	var comparison := ""
	if option_id == "compare" or option_id == "carbon" or (skill == "Forbidden knowledge" and option_id == "special"):
		if not file.has("demonstration") or option_id != "compare":
			file.demonstration = scene_id
			file.proof = true
			comparison = knowledge[id].result if option_id == "compare" else scene.beat.special_result if option_id == "special" else "The far sheet beads with water. The clerk registers the two addresses separately."
		else:
			var custody := "sealed" if scene.follow else "open"
			comparison = scene.beat.get("filed","The clerk takes the last sheet.") if scene.follow else scene.beat.reply_result

			if custody != trades[id].terms:
				if not file.get("filing_objected",false):
					comparison += " " + str(trades[id].reason)
				file.filing_objected = true
			else:
				person.trust = mini(10,person.trust+1)
	if scene.last:
		var disposition := "backed"
		if option_id == "file":
			disposition = "sealed"
		elif option_id == "expose" or file.exposure > file.support:
			disposition = "exposed"
		file.ending = disposition
		if not patient.is_empty():
			var subject: Dictionary = game.circuit_person(patient)
			subject.status = ("dead" if patient == "Alf" else "missing") if disposition == "exposed" else "alive" if disposition == "backed" else "fate_unknown"
		reaction = cases[id].endings[disposition]
		if option_id == "special" and scene.beat.has("special_filed"):
			reaction = str(scene.beat.special_filed) + " " + reaction
	elif option_id == "allege":
		reaction = cases[id].objection
	elif option_id == "carbon":
		reaction = "The dry sheet stays dry. On the far side the other surface beads with water. We put both addresses under separate seals."
	elif option_id == "pressure":
		reaction = scene.beat.threat_result
	elif not scene.follow:
		reaction = scene.beat.special_result if option_id == "special" else scene.beat.reply_result
	elif option_id == "file":
		reaction = "Entered without amendment."
	else:
		reaction = scene.beat.special_filed if option_id == "special" else scene.beat.filed
	if comparison != "":
		reaction = comparison + (" " + reaction if scene.last else "")
	file.history.append({"night":int(game.apartment().night),"scene":scene_id,"option":option_id,"skill":skill,"line":option.line,"reaction":reaction})
	var actor := witness_name(game,id)
	var prior_relationship: Dictionary = {}
	var relationship_changed: bool = scene.follow or skill == "Intimidation"
	if relationship_changed:
		prior_relationship = game.apartment().get("relationships",{}).get(actor,{}).duplicate(true)
		if skill == "Intimidation":
			game.change_relationship(actor,-1)
		elif scene.follow:
			game.award_relationship_stage(actor)
	if game.save() == OK:
		return true
	if relationship_changed:
		var relationships: Dictionary = game.apartment().relationships
		if prior_relationship.is_empty():
			relationships.erase(actor)
		else:
			relationships[actor] = prior_relationship
	if existed:
		cases_file[id] = before
	else:
		cases_file.erase(id)
	person.merge(previous_person, true)
	if scene.last and not patient.is_empty():
		if previous_patient.is_empty():
			people.erase(patient)
		else:
			people[patient] = previous_patient
	return false

func witness_name(game, id: String) -> String:
	return cases[id].get("name", game.social_actor(id))

func destination(id: String) -> String:
	var site: String = cases[id].commission.site
	return Circuit.ROOMS[site.substr(1).to_int()][0] if site.begins_with("d") else Circuit.ANNEXES[site][0]

func can_refer(game, id: String) -> bool:
	if not available(game, id):
		return false
	var file := record(game, id)
	var person: Dictionary = game.circuit_person(witness_name(game, id))
	var work: Dictionary = file.get("trade",{})
	if work.get("custody","") == "expert": return false
	if not work.get("agreed",true):
		match trades[id].dispute:
			"stop": return false
			"second":
				if staff_source(game,id).is_empty(): return false
	return can_help(game,id) and file.get("ending") == "backed" and not file.has("commission") and person.trust > person.suspicion

func decide_referral(game, id: String, carry: bool) -> bool:
	var ledger: Dictionary = game.circuit_file()
	if not can_refer(game, id) or (carry and not ledger.get("courier", "").is_empty()):
		return false
	var file := record(game, id)
	file.commission = "carrying" if carry else "declined"
	if carry:
		ledger.courier = id
	if game.save() == OK:
		return true
	file.erase("commission")
	if carry:
		ledger.erase("courier")
	return false

func deliver(game) -> String:
	var duel: Dictionary = game.state.get("visitor_duel", {})
	if game.state.result != "guest_win" or not duel.has("room") or duel.restricted or duel.get("perspective", -1) >= 0:
		return ""
	var site: String = duel.get("local_qualifier", "d%d" % duel.room)
	var ledger: Dictionary = game.circuit_file()
	var id: String = ledger.get("courier", "")
	if not cases.has(id) or cases[id].commission.site != site or record(game, id).get("commission") != "carrying":
		return ""
	record(game, id).commission = "delivered"
	game.award_relationship_stage(witness_name(game,id))
	ledger.erase("courier")
	var receipt := "%s signed for the %s. Your invitation is on file." % [destination(id), cases[id].exhibit]
	game.family_letter("delivery_%s_%s" % [game.state.color,id],destination(id)+" · Countersigned receipt",receipt)
	return receipt

func report_delivery(game, id: String, in_person := false) -> bool:
	if not game.story_available() or case_status(game,id) != "awaiting_report": return false
	var file := record(game,id)
	var witness := witness_name(game,id)
	var archive := "You filed the signed receipt. The exhibit stayed with the scorer at %s." % destination(id)
	var report := archive
	var recipient := ""
	if can_help(game,id):
		recipient = witness
		report = "You sent %s a copy of the signed receipt. The scorer kept the exhibit." % witness
		if in_person: report = "“" + str(cases[id].delivery_reply) + "”"
	file.receipt_reported = true
	file.receipt_report = {"text":report,"recipient":recipient,"night":int(game.apartment().night)}
	if game.save() == OK: return true
	file.erase("receipt_reported")
	file.erase("receipt_report")
	game.capture_snapshot()
	return false

func delivery_report(game, id: String) -> String:
	return record(game,id).get("receipt_report",{}).get("text","You filed the signed receipt.")

# Inspection follows the saved chain of custody, including a closed delivery.
func exhibit_use(game,id: String) -> String:
	var file := record(game,id)
	var title: String = cases[id].title
	match file.get("commission",""):
		"carrying": return directions(game,id)
		"delivered":
			var receipt := "The scorer at %s has the exhibit." % destination(id)
			if file.get("receipt_reported",false): return receipt + " Your signed receipt is on file."
			return receipt + " Open “%s” at the apartment desk and report the signed receipt." % title
		"declined": return "You closed this delivery. The exhibit is recorded in “%s”." % title
	if can_refer(game,id):
		if game.circuit_file().get("courier","") != "": return "Finish your current delivery, then open “%s” at the apartment desk to collect this exhibit." % title
		return "Open “%s” at the apartment desk and choose Carry the exhibit to take it to the qualifier for %s." % [title,destination(id)]
	if file.has("ending") or file.get("offer","") == "abandoned":
		return "Filed in “%s”. Read the case notes at the apartment desk." % title
	return "Open “%s” at the apartment desk to consult the document alongside %s’s statement." % [title,witness_name(game,id)]

func receipt_terms(game,id: String, deck_id := "") -> String:
	var site: String = cases[id].commission.site
	var annex := Circuit.ANNEXES.has(site)
	var index: int = Circuit.district(site) if annex else site.substr(1).to_int()
	var custody: String = game.exhibit_custody(index,site if annex else "",deck_id)
	if custody != "": return custody
	if deck_id != "" and (deck_id != game.state.color or not game.story_available()): return ""
	var terms: Dictionary = game.private_terms(index,site if annex else "")
	return terms.note if terms.note != "" else "Your invitation stands. Entry costs %d credits." % terms.due

func return_exhibit(game, id: String) -> bool:
	var ledger: Dictionary = game.circuit_file()
	if not game.story_available() or ledger.get("courier", "") != id or record(game,id).get("commission") != "carrying":
		return false
	var file := record(game,id)
	file.commission = "declined"
	ledger.erase("courier")
	if game.save() == OK:
		return true
	file.commission = "carrying"
	ledger.courier = id
	return false

func stake_lead(ledger: Dictionary) -> String:
	return {"nell":"nell","bell":"osric"}.get(ledger.get("first_stake",{}).get("backer",""),"")

func has_lead(game, id: String) -> bool:
	if LocalInvestigations.replaces_legacy(game,id): return false
	if id == "juno" and game.Ninth.WardCase.replaces_old_file(game): return false
	if id == "ida" and Ringside.replaces_old_file(game): return false
	var ledger: Dictionary = game.circuit_file()
	if ledger.get("champion_references",{}).has(id) or not staff_source(game,id).is_empty(): return true
	return id == stake_lead(ledger) or (id in ["ellis","mara","vane"] and Reckonings.scene(game,id) != "") or has_corroboration(game,id) or id in ledger.get("spoken_leads", []) or id in ledger.get("work_contacts",[]) or not record(game, id).is_empty()

func hear_lead(game, id: String, speaker: String) -> bool:
	if not available(game,id): return false
	var ledger: Dictionary = game.circuit_file()
	if id in ledger.get("spoken_leads",[]): return true
	var leads: Array = ledger.get_or_add("spoken_leads",[])
	var sources: Dictionary = ledger.get_or_add("spoken_lead_sources",{})
	leads.append(id)
	sources[id] = {"speaker":speaker,"venue":game.venue().name,"night":int(game.apartment().night)}
	if game.save() == OK: return true
	leads.erase(id)
	sources.erase(id)
	game.capture_snapshot()
	return false

func lead_source(game, id: String) -> String:
	var staff := staff_source(game,id)
	if staff != "": return staff
	var ledger: Dictionary = game.circuit_file()
	var meeting: Dictionary = ledger.get("spoken_lead_sources",{}).get(id,{})
	if not meeting.is_empty():
		return "%s spoke to you at %s on night %d." % [meeting.speaker,meeting.venue,meeting.night]
	var champion: String = ledger.get("champion_references",{}).get(id,"")
	if champion != "": return champion
	if id == stake_lead(ledger):
		return "%s left a note on your Copper Cellar entry receipt." % witness_name(game,id)
	return ""

func lead_line(game, id: String, referred := false, in_person := false) -> String:
	var whose := witness_name(game,id)+"’s" if referred else "my"
	if in_person:
		return "Ask me about “%s” here, or find it under Threads in your journal later." % cases[id].title
	return "Look for “%s” under Threads in your journal. Open %s statement there when you’re ready." % [cases[id].title,whose]

func open_delivery_lead(game) -> String:
	var ledger: Dictionary = game.circuit_file()
	if ledger.get("courier","") != "": return ""
	for id in ledger.get("witness_statements",{}):
		if not can_refer(game,id): continue
		var site: String = cases[id].commission.site
		var annex := Circuit.ANNEXES.has(site)
		var district: int = Circuit.district(site) if annex else site.substr(1).to_int()
		if game.circuit_access(district) and (not annex or game.venue_reached(site)):
			return "%s can send the %s to %s. Open their statement and choose Carry the exhibit before playing the free qualifier." % [witness_name(game,id),cases[id].exhibit,destination(id)]
	return ""

func carried_exhibit_for(game, site: String) -> String:
	var id: String = game.circuit_file().get("courier","")
	if cases.has(id) and cases[id].commission.site == site:
		return cases[id].exhibit
	return ""

func directions(game, id: String) -> String:
	var site: String = cases[id].commission.site
	var annex := Circuit.ANNEXES.has(site)
	var district: int = Circuit.district(site) if annex else site.substr(1).to_int()
	var level: int = game.private_room_level(district,site if annex else "")
	var host: Dictionary = game.venue_at(level)
	if not game.venue_reached(host.id):
		return "Keep the exhibit until you unlock %s (campaign table %d). The free qualifier for %s is there." % [host.name,level,destination(id)]
	var hours: String = game.Week.hours(host.id)
	var closed: String = game.Week.closure(host.id,game.apartment().night)
	if closed != "": hours += ". "+closed+" Rest at home to advance the day."
	return "The scorer at the qualifying table signs your receipt when you win.\n%s Win the free qualifier for %s.\nOpening nights · %s" % [game.private_room_directions(district,site if annex else ""),destination(id),hours]

func whereabouts(game, id: String) -> String:
	var site: String = cases[id].aftermath_venue
	if not game.venue_reached(site):
		return ""
	for level in range(1,13):
		var room: Dictionary = game.venue_at(level)
		if room.id == site:
			return "See what happened at %s. Visit the bar and look around." % room.name
	return ""

func room_changes(game) -> Array:
	var out := []
	if not game.story_available():
		return out
	var files: Dictionary = game.circuit_file().get("witness_statements", {})
	for id in files:
		var arc: Dictionary = cases.get(id, {})
		var ending: String = files[id].get("ending", "")
		if arc.get("aftermath_venue", "") == game.venue().id and arc.aftermath.has(ending):
			var account: String = arc.aftermath[ending]
			if files[id].has("trade"):
				account += " " + working_result(id,files[id])
			out.append({"speaker":"The night ledger","text":account, "case_title":arc.title, "memory":"case/"+id+"/"+ending})
	return out
