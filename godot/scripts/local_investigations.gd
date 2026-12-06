extends RefCounted

const Cases = preload("res://data/local_investigations.json")
const Indicators = preload("res://scripts/quest_indicators.gd")
const Crate = preload("res://scripts/cellar_investigation.gd")
const WashTicket = preload("res://scripts/wash_ticket.gd")
const ClockCase = preload("res://scripts/clock_investigation.gd")
const Ringside = preload("res://scripts/ringside_investigation.gd")
const PREFIX := "investigation/"

static func definitions() -> Dictionary:
	return Cases.data

static func key(id: String) -> String:
	return PREFIX + id

static func owns_key(thread: String) -> bool:
	return thread.begins_with(PREFIX) and definitions().has(thread.trim_prefix(PREFIX))

static func replaces_legacy(game, id: String) -> bool:
	if not definitions().has(id) or not game.Ninth.active(game): return false
	var ledger: Dictionary = game.circuit_file()
	if ledger.has(key(id)): return true
	return (
		ledger.get("witness_statements",{}).get(id,{}).is_empty()
		and id not in ledger.get("spoken_leads",[])
		and id not in ledger.get("work_contacts",[])
		and not ledger.get("journal_read",{}).has("witness/"+id)
		and not ledger.get("champion_references",{}).has(id)
	)

static func record(game, id: String) -> Dictionary:
	return game.circuit_file().get(key(id),{})

static func abandoned(game, id: String) -> bool:
	return game.progress(game.state.color).get("journal_choices",{}).get("abandoned",{}).has(key(id))

static func heard_only(game, id: String) -> bool:
	return record(game,id).get("offer_status","accepted") != "accepted"

static func pending(game, id: String) -> bool:
	var case_file := record(game,id)
	return not case_file.is_empty() and not heard_only(game,id) and not case_file.has("filing") and not abandoned(game,id)

static func on_floor(game) -> bool:
	return game.Ninth.active(game) and not game.match_in_progress() and not game.state.get("practice",false)

static func can_speak(game, actor: String, site: String) -> bool:
	return game.patron_available(actor) and not game.Social.refuses(game,actor) and not game.Household.distant(game,actor) and game.at_night_post(actor,site) and game.NightRoster.busy(game,actor,site).is_empty()

# The public scorer recognises a completed correction that helped the person
# who brought the case. Sealed reports and false accusations earn no backing.
static func earned_backing(ledger: Dictionary) -> bool:
	for entry: String in ledger:
		if entry.begins_with(PREFIX) and ledger[entry].get("correction",false) and named_actors(ledger[entry]).is_empty(): return true
	var crate: Dictionary = ledger.get(Crate.KEY,{})
	if crate.get("stage","") == "completed":
		match crate.get("disposition",""):
			"private":
				if Crate.private_repaid(crate.findings): return true
			"public":
				if crate.findings == [1,2,0]: return true
	var wash: Dictionary = ledger.get(WashTicket.KEY,{})
	if wash.get("finding","") == "before" and wash.get("disposition","") != "hold": return true
	var clock: Dictionary = ledger.get(ClockCase.KEY,{})
	if int(clock.get("accuracy",-1)) == ClockCase.ASSESSMENT.size() and clock.get("filing","") in ["notice","privacy"]: return true
	var ringside: Dictionary = ledger.get(Ringside.KEY,{})
	var answers: Array = ringside.get("answers",[])
	if answers.size() == Ringside.QUESTIONS.size():
		var decision: int = ringside.get("decision",-1)
		if decision == 1 and answers[1] == "promoter" and answers[2] == "absent": return true
		if decision == 0 and range(answers.size()).all(func(i): return answers[i] == Ringside.QUESTIONS[i][2]): return true
	return false

static func publicly_named(game, actor: String) -> bool:
	if actor.is_empty(): return false
	var ledger: Dictionary = game.circuit_file()
	var crate: Dictionary = ledger.get(Crate.KEY,{})
	if Crate.named_worker(crate) == actor and int(game.apartment().night) > int(crate.get("closed_night",0)): return true
	if actor == WashTicket.CARRIER and ledger.get(WashTicket.KEY,{}).get("roy_blamed",false): return true
	if actor == ClockCase.SERVER and ledger.get(ClockCase.KEY,{}).get("leo_blamed",false): return true
	if actor == Ringside.IVY and Ringside.ivy_named(ledger.get(Ringside.KEY,{})): return true
	for entry: String in ledger:
		if entry.begins_with(PREFIX) and actor in named_actors(ledger[entry]): return true
	return false

static func named_actors(file: Dictionary) -> Array:
	return file.get("blamed_actors",[file.blamed] if file.has("blamed") else [])

static func followup_entries(file: Dictionary) -> Array:
	return file.get("followups",[file.followup] if file.has("followup") else [])

static func allegation_options(case: Dictionary) -> Array:
	var options: Array = [] if case.get("blame",[]).is_empty() else [case.blame]
	if not options.is_empty():
		for alias in case.get("also_blames",[]):
			options.append(alias + case.blame.slice(2))
	options.append_array(case.get("named_allegations",[]))
	return options

static func speaks_freely(game, actor: String) -> bool:
	if publicly_named(game,actor): return false
	var rapport: int = game.relationship_value(actor)
	var person: Dictionary = game.circuit_file().people.get(actor,{})
	var trust: int = int(person.get("trust",0)) - int(person.get("suspicion",0))
	if trust < 0 or rapport < 4: return false
	if rapport >= 6: return true
	var home: Dictionary = game.apartment()
	var id: String = game.backstories.ids.get(actor,"")
	var bond: String = game.Relationships.courtship(home.get("following",{}).get("people",{}).get(actor,{}))
	var friend: bool = home.get("company",{}).get("friends",{}).has(id) or home.get("service_friends",{}).has(actor)
	return trust >= 2 or friend or game.relationship_record(actor).get("challenge_win",false) or bond in ["friend","romance"] or game.Household.resident(game) == actor

static func can_add_account(game, case: Dictionary, file: Dictionary) -> bool:
	if file.has("supplement") or file.has("refusal") or not file.has("account"): return false
	var previously_candid: bool = file.account[0] == case.account[0] and file.account[1] != case.account[4]
	if file.get("account_candid",previously_candid): return false
	return int(game.apartment().night) > int(file.account[2]) and speaks_freely(game,case.account[0])

static func can_report(game, id: String) -> bool:
	if not pending(game,id): return false
	var case_file := record(game,id)
	if definitions()[id].get("conversation_only",false): return true
	return case_file.has("proof") and case_file.has("account") and game.apartment().night > int(case_file.ready_night)

static func speaker_for_report(game, case: Dictionary) -> String:
	if can_speak(game,case.owner[0],case.owner[1]): return case.owner[0]
	if can_speak(game,case.deputy,case.owner[1]): return case.deputy
	return ""

static func report_contacts(game, case: Dictionary) -> String:
	if game.playing_as(case.owner[0]): return case.deputy
	if game.playing_as(case.deputy): return case.owner[0]
	return "%s or %s" % [case.owner[0],case.deputy]

static func filing_caption(game, case: Dictionary, disposition: int) -> String:
	var captions: Array = case.get("filings",[])
	if game.playing_as(case.owner[0]): captions = case.get("persona_filings",captions)
	return captions[disposition] if disposition >= 0 and disposition < captions.size() else ""

static func filing_choices(game, case: Dictionary) -> Array:
	if case.has("filing_branches"):
		var choices := []
		for branch: Dictionary in case.filing_branches:
			var alternate: String = branch.get("persona_caption","")
			choices.append({"key":branch.id,"caption":alternate if game.playing_as(case.owner[0]) and not alternate.is_empty() else branch.caption,
				"critical":branch.get("critical",not case.get("conversation_only",false))})
		return choices
	return range(case.filings.size()).map(func(i): return {"key":i,"caption":filing_caption(game,case,i)})

static func can_open(game, id: String) -> bool:
	if not replaces_legacy(game,id): return false
	var chapters: Dictionary = game.Ninth.record(game).choices
	if chapters.is_empty() or not definitions()[id].get("required",[]).all(func(site): return chapters.has(site)): return false
	var chapter: String = definitions()[id].get("after_chapter","")
	if not chapter.is_empty() and not chapters.has(chapter): return false
	var predecessor: String = definitions()[id].get("after_case","")
	if not predecessor.is_empty():
		var filing: Dictionary = record(game,predecessor).get("filing",{})
		if filing.is_empty(): return false
		var required: String = definitions()[id].get("after_outcome","")
		if not required.is_empty():
			var legacy := ["public","private","sealed"]
			var branch: String = filing.get("branch",legacy[int(filing.disposition)])
			if branch != required: return false
	if id in ["len","alice_dyer"]:
		var actor: String = definitions()[id].owner[0]
		return game.Ninth.passenger_returned(game,actor) if game.playing_as(actor) else game.Ninth.recovered_witness(game,actor)
	return true

static func ruling_reply(case: Dictionary, file: Dictionary, actor: String) -> String:
	if file.filing.has("later"):
		return str(file.filing.later.get(actor,""))
	return ruling_reply_current(case.get("legacy_layout",case),file,actor,case)

static func ruling_reply_current(layout: Dictionary, file: Dictionary, actor: String, case := {}) -> String:
	if case.is_empty(): case = layout
	if actor in named_actors(file):
		var allegations := allegation_options(layout)
		for row in allegations:
			if row[2] == actor and int(row[0]) < file.filing.answers.size() and file.filing.answers[int(row[0])] == int(row[1]): return row[4]
		# An archived ruling may predate a newly authored allegation mapping.
		if not layout.get("blame",[]).is_empty() and actor == layout.blame[2]: return layout.blame[4]
	var disposition := int(file.filing.disposition)
	if disposition == 2: return case.sealed_line if actor == case.owner[0] else ""
	if not file.get("correction",false):
		return case.inconclusive_line if actor == case.owner[0] and named_actors(file).is_empty() else ""
	if actor != case.success_actor: return ""
	return case.private_line if disposition == 1 else case.success_line

static func topics(game, actor: String, site: String, case_id := "") -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	if not game.Ninth.active(game) or game.state.get("practice",false) or not can_speak(game,actor,site): return options
	var ids := definitions().keys() if case_id.is_empty() else ([case_id] if definitions().has(case_id) else [])
	for id: String in ids:
		var case: Dictionary = definitions()[id]
		var case_file := record(game,id)
		if case_file.is_empty() or heard_only(game,id):
			if site == case.owner[1] and can_open(game,id):
				var declined: bool = case_file.get("offer_status","") == "declined"
				if declined and game.apartment().night <= int(case_file.offer_night): continue
				if actor == case.owner[0]:
					options.append({"id":id,"action":"offer","caption":"Reconsider “%s”" % case.title if declined else case.offer,"speech":case.opening,"declined":declined})
				elif actor == case.deputy and case.has("deputy_opening") and (
						game.playing_as(case.owner[0]) or case.get("authored_quest",false) and not can_speak(game,case.owner[0],site)):
					options.append({"id":id,"action":"offer","caption":"Reconsider “%s”" % case.title if declined else case.deputy_offer,"speech":case.deputy_opening,"declined":declined})
			continue
		if not pending(game,id):
			if case_file.has("filing") and game.apartment().night > int(case_file.filing.night) and not followup_entries(case_file).any(func(receipt): return receipt[0] == actor) and not ruling_reply(case,case_file,actor).is_empty():
				var subject := "Ask how things turned out in “" if case.get("conversation_only",false) else ("Ask what came of the papers in “" if int(case_file.filing.disposition) == 2 else "Ask about the ruling in “")
				options.append({"id":id,"action":"after","caption":subject+case.title+"”"})
			continue
		if not case.get("conversation_only",false) and actor == case.account[0] and site == case.account[1]:
			if not case_file.has("account") and not case_file.has("refusal"):
				options.append({"id":id,"action":"account","caption":case.account[2]})
			elif not str(case.get("follow_up","")).is_empty() and can_add_account(game,case,case_file):
				options.append({"id":id,"action":"supplement","caption":case.follow_up})
		if not str(case.amend[2]).is_empty() and actor == case.amend[0] and site == case.amend[1] and case_file.has("proof") and case_file.has("account") and not case_file.has("amend"):
			options.append({"id":id,"action":"amend","caption":case.amend[2]})
		if site == case.owner[1] and can_report(game,id) and actor == speaker_for_report(game,case):
			options.append({"id":id,"action":"report","caption":case.report})
	return options

static func authored_contacts(game, site: String) -> Array:
	var contacts: Array = []
	if not on_floor(game): return contacts
	for id: String in definitions():
		var case: Dictionary = definitions()[id]
		if not case.get("authored_quest",false): continue
		var cast: Array = [[case.owner[0],case.owner[1]],[case.deputy,case.owner[1]]]
		if not case.get("conversation_only",false): cast += [case.account,case.amend]
		for person: Array in cast:
			if person[1] == site and person[0] not in contacts and not topics(game,person[0],site,id).is_empty():
				contacts.append(person[0])
	return contacts

static func files_at(game, site: String, case_id := "") -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	if not game.Ninth.active(game) or game.state.get("practice",false): return options
	var ids := definitions().keys() if case_id.is_empty() else ([case_id] if definitions().has(case_id) else [])
	for id: String in ids:
		if not pending(game,id): continue
		var case: Dictionary = definitions()[id]
		var case_file := record(game,id)
		if case.get("conversation_only",false): continue
		if site == case.proof[0] and not case_file.has("proof"):
			options.append({"id":id,"action":"proof","caption":case.proof[1]})
		if site == case.account[1] and not case_file.has("account") and (case_file.has("refusal") or not can_speak(game,case.account[0],site)):
			options.append({"id":id,"action":"fallback","caption":"Read the clerk’s copy for “"+case.title+"”"})
	return options

static func notice(game, actor: String, site: String) -> Dictionary:
	var choices := topics(game,actor,site).filter(func(topic): return topic.action != "after" and not topic.get("declined",false))
	if choices.is_empty(): return {}
	var report := choices.filter(func(topic): return topic.action == "report")
	var topic: Dictionary = choices[0] if report.is_empty() else report[0]
	return {"symbol":"?" if topic.action == "report" else "!","colour":Indicators.OPTIONAL,"tip":definitions()[topic.id].title}

static func write(game, id: String, updated: Dictionary) -> bool:
	var ledger: Dictionary = game.circuit_file()
	var previous := record(game,id)
	ledger[key(id)] = updated
	if game.save() == OK: return true
	if previous.is_empty(): ledger.erase(key(id))
	else: ledger[key(id)] = previous
	game.capture_snapshot()
	return false

static func exchange(game, id: String, action: String, actor := "") -> String:
	if not on_floor(game) or not definitions().has(id): return ""
	var site: String = game.venue().id
	var available := files_at(game,site) if actor.is_empty() else topics(game,actor,site)
	var topic_action := "offer" if action in ["hear_offer","decline_offer"] else action
	if not available.any(func(entry): return entry.id == id and entry.action == topic_action): return ""
	var case: Dictionary = definitions()[id]
	var file := record(game,id).duplicate(true)
	var night: int = game.apartment().night
	var line := ""
	match action:
		"after":
			line = ruling_reply(case,file,actor)
			file.followups = followup_entries(file).duplicate()
			file.followups.append([actor,line,night])
			file.erase("followup")
		"hear_offer","decline_offer","offer":
			line = case.opening if actor == case.owner[0] else case.deputy_opening
			if file.is_empty(): file.opening = [actor,line,night]
			if action == "hear_offer" and file.has("offer_status"): return line
			file.offer_status = {"hear_offer":"heard","decline_offer":"declined","offer":"accepted"}[action]
			file.offer_night = night
		"account":
			if case.has("decline_account") and publicly_named(game,actor):
				line = case.decline_account
				file.refusal = [actor,line,night]
			else:
				file.account_candid = speaks_freely(game,actor)
				line = case.account[3] if file.account_candid else case.account[4]
				file.account = [actor,line,night]
				file.ready_night = night
		"supplement":
			line = case.account[3]
			file.supplement = [actor,line,night]
		"proof":
			line = case.proof[2]
			file.proof = [case.proof[1],line,night]
			file.ready_night = night
		"fallback":
			line = case.account[5]
			file.account = ["Clerk’s signed copy",line,night]
			file.ready_night = night
		"amend":
			if case.has("protects") and publicly_named(game,case.protects):
				line = case.protective_amendment
			else:
				line = case.amend[3] if speaks_freely(game,actor) else case.guarded_amendment
			file.amend = [actor,line,night]
		_:
			return ""
	if not write(game,id,file): return ""
	return line

static func submit(game, id: String, actor: String, answers: Array, selection: Variant) -> String:
	if not on_floor(game) or not definitions().has(id): return ""
	if not topics(game,actor,game.venue().id).any(func(topic): return topic.id == id and topic.action == "report"): return ""
	var case: Dictionary = definitions()[id]
	var branch: Dictionary = {}
	var disposition := -1
	if case.has("filing_branches"):
		for option: Dictionary in case.filing_branches:
			if option.id == selection:
				branch = option
				disposition = int(option.style)
				break
	elif selection is int:
		disposition = selection
	if disposition not in [0,1,2] or answers.size() != case.findings.size(): return ""
	var facts := 0
	var answer_text: Array[String] = []
	for i in answers.size():
		if not answers[i] is int or answers[i] < 0 or answers[i] >= case.findings[i][1].size(): return ""
		if answers[i] == int(case.findings[i][2]): facts += 1
		answer_text.append(str(case.findings[i][1][answers[i]]))
	var accurate: bool = facts == case.findings.size()
	var conversation: bool = case.get("conversation_only",false)
	var file := record(game,id).duplicate(true)
	var caption: String = filing_caption(game,case,disposition)
	if not branch.is_empty():
		caption = branch.persona_caption if game.playing_as(case.owner[0]) and not str(branch.persona_caption).is_empty() else branch.caption
	file.filing = {"answers":answers.duplicate(),"answer_text":answer_text,"caption":caption,
		"disposition":disposition,"facts":facts,"night":game.apartment().night,"speaker":actor,
		"branch":branch.get("id",["public","private","sealed"][disposition])}
	var outcome_index := 4 if disposition == 2 else disposition * 2 + int(not accurate)
	file.outcome = case.outcomes[outcome_index] if branch.is_empty() else branch.success if accurate else branch.failure
	file.correction = not conversation and accurate and disposition != 2
	var home: Dictionary = game.apartment()
	var relationships: Dictionary = home.get("relationships",{}).duplicate(true)
	var wallet: Dictionary = game.progress(game.state.color)
	var credits: int = wallet.credits
	if disposition == 0 and not conversation:
		var accused := []
		for row in allegation_options(case):
			if answers[int(row[0])] != int(row[1]) or row[2] in accused: continue
			accused.append(row[2])
			file.outcome += " " + str(row[3])
			game.change_relationship(row[2],-2)
		if not accused.is_empty():
			file.blamed = accused.front()
			file.blamed_actors = accused
	var later := {}
	for contact: String in named_actors(file):
		var line := ruling_reply_current(case,file,contact)
		if not line.is_empty(): later[contact] = line
	if branch.is_empty():
		for contact: String in [case.owner[0],case.success_actor]:
			var line := ruling_reply_current(case,file,contact)
			if not line.is_empty(): later[contact] = line
	elif not later.has(case.owner[0]):
		var target: String = case.success_actor if accurate and disposition != 2 and not conversation else case.owner[0]
		var line: String = branch.later_success if accurate else branch.later_failure
		if not line.is_empty() and (accurate or later.is_empty()): later[target] = line
	file.filing.later = later
	if file.correction: game.change_relationship(case.owner[0],1)
	var rapport := int(branch.get("rapport",0))
	if rapport != 0: game.change_relationship(case.owner[0],rapport)
	var reward: int = game.credit_reward(facts * 2 + int(branch.get("credits",0)))
	wallet.credits += reward
	file.reward = reward
	if write(game,id,file):
		var award := " You receive %d credits." if branch.get("credits",0) > 0 else " The clerk paid %d credits for your supported findings."
		return str(file.outcome) + (award % reward if reward else "")
	home.relationships = relationships
	wallet.credits = credits
	game.capture_snapshot()
	return ""

static func notes(game, id: String) -> Array:
	var case: Dictionary = definitions()[id]
	var file := record(game,id)
	var entries := []
	var steps := ["opening","refusal","account","proof","supplement","amend"].filter(func(step): return file.has(step))
	# Group by evening, keeping the established reading order within an evening.
	var nights := []
	for step in steps:
		var night := int(file[step][2])
		if night not in nights: nights.append(night)
	nights.sort()
	for night in nights:
		for step in steps:
			var item: Array = file[step]
			if int(item[2]) != night: continue
			var caption := str(item[0])
			if step == "refusal": caption += " · Declined to speak"
			if step == "supplement": caption += " · Further account"
			if step == "amend": caption += " · Amended account"
			entries.append([caption + " · Night %d" % night,item[1]])
	if file.has("filing"):
		var filed: Array = file.filing.get("answer_text",[])
		var layout: Dictionary = case.get("legacy_layout",case)
		if not file.filing.has("answer_text"):
			for i in mini(file.filing.answers.size(),layout.findings.size()):
				var answer := int(file.filing.answers[i])
				if answer >= 0 and answer < layout.findings[i][1].size(): filed.append(layout.findings[i][1][answer])
		if not filed.is_empty(): entries.append(["Your account"," ".join(filed)])
		entries.append(["Your decision" if case.get("conversation_only",false) else "Your filing",
			file.filing.get("caption",filing_caption(game,case,int(file.filing.disposition)))])
		entries.append(["Result",file.outcome])
		for reply: Array in followup_entries(file):
			entries.append(["%s · Later visit · Night %d" % [reply[0],reply[2]],reply[1]])
	elif heard_only(game,id):
		entries.append(["Night %d" % file.offer_night,"You declined the request." if file.offer_status == "declined" else "You heard the request and left it unanswered."])
	return entries

static func brief(game, id: String) -> Dictionary:
	var case: Dictionary = definitions()[id]
	var file := record(game,id)
	var premise: String = case.get("summary","%s told you, “%s”" % [file.opening[0],file.opening[1]])
	var lead := {"title":case.title,"summary":file.get("outcome",premise),"objective":"","route":""}
	if heard_only(game,id):
		var owner := str(file.opening[0])
		var venue := site_name(game,case.owner[1])
		lead.objective = "You declined. Speak to %s at %s on another evening if you change your mind." % [owner,venue] if file.offer_status == "declined" else "If you want to help, speak to %s at %s and accept the request." % [owner,venue]
		return lead
	if not pending(game,id): return lead
	for step: String in case.get("progress_notes",{}):
		if file.has(step): lead.summary += " " + str(case.progress_notes[step])
	var owner_site: String = site_name(game,case.owner[1])
	var proof_site: String = site_name(game,case.proof[0])
	var destination: String = case.owner[1]
	if case.get("conversation_only",false):
		var contact := speaker_for_report(game,case)
		lead.objective = "Speak to %s at %s." % [contact if not contact.is_empty() else report_contacts(game,case),owner_site]
	elif not file.has("account"):
		destination = case.account[1]
		var witness_site := site_name(game,destination)
		if file.has("refusal"):
			lead.objective = "%s declined to speak. Read the clerk’s signed copy at %s." % [case.account[0],witness_site]
		elif game.public_closure(destination).is_empty() and not can_speak(game,case.account[0],destination):
			lead.objective = "Read the clerk’s signed copy at %s for %s’s account." % [witness_site,case.account[0]]
		elif case.has("account_subject"):
			lead.objective = "Ask %s at %s %s." % [case.account[0],witness_site,case.account_subject]
		else:
			lead.objective = "At %s, ask %s “%s”" % [witness_site,case.account[0],case.account[2]]
	elif not file.has("proof"):
		destination = case.proof[0]
		lead.objective = "%s at %s." % [case.proof[1],proof_site]
	elif can_report(game,id):
		var speaker := speaker_for_report(game,case)
		lead.objective = "Give your findings to %s at %s." % [speaker,owner_site] if not speaker.is_empty() else "Give your findings at %s on a shift when %s can receive them." % [owner_site,report_contacts(game,case)]
	else:
		lead.objective = "Bring your findings back to %s on a later open evening. Ask for %s." % [owner_site,report_contacts(game,case)]
	var level := site_level(game,destination)
	var barrier: String = game.travel_barrier(level) if level > 0 else game.public_closure(destination)
	if not barrier.is_empty():
		lead.objective = barrier + " " + str(lead.objective)
		if not game.public_closure(destination).is_empty() and not file.has("account") and not file.has("refusal"):
			lead.objective += " If the witness is away, read the clerk’s signed copy there."
	lead.route = "Open the World Map and visit %s during opening hours (%s)." % [site_name(game,destination),game.Week.hours(destination)]
	return lead

static func site_level(game, site: String) -> int:
	for level in range(1,game.LEVELS+1):
		if game.venue_at(level).id == site: return level
	return 0

static func site_name(game, site: String) -> String:
	var level := site_level(game,site)
	return game.venue_at(level).name if level > 0 else site
