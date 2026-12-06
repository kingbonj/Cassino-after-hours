extends RefCounted

const KEY := "investigation/blue_wash_ticket"
const TITLE := "The blue wash ticket"
const OWNER := "Ruth Dyer"
const BARMAN := "Conrad Silk"
const CARRIER := "Roy Mott"
const SITE := "casino"
const KNOWLEDGE := "dyer/wash_ticket"
const OPENING := "The Palace held my new laundry licence over six napkins. They claim I stained them. I wrote their colour on the ticket before I put them in water. The woman I want to hire has already turned down one week's work waiting for me. Will you ask Roy what he delivered?"
const RUTH := "The bag was damp at the bottom. I counted six napkins and wrote 'blue at intake'. Number 41. I left them on the dry shelf because I had a wedding wash in both tubs."
const ROY := "I signed for six white napkins. That's the despatch slip. My initials are in the box. I counted the corners through the mouth of the bag. I can't tell you anything about the cloth after she took it."
const ROY_GUARDED := "Read the slip before you put anything else to my name. Bag 41, six white napkins. I signed the box. That's all I'm saying on shift."
const ORDER := "The exhibition manager had six napkins dyed for the blue table. He charged the dyer to the bar, so I copied the numbers. Look at his order before you take my word for it. Six indigo, bag 41, stamped the day before the laundry signed for it."
const ROY_AMENDMENT := "That's my bag number. I read 'white napkins' off the old stock label. They were still wet when I twisted the top to carry it. I ought to have looked before I signed. Leave me to tell Conrad myself if you can."
const FALLBACK := "Roy left his despatch copy in the drawer. You can read it here. It says 'six white', bag 41. The initials are his. He'll need his own copy when the manager asks what he counted."
const FINDINGS := {
	"before": "The Palace ordered six blue napkins before Ruth took delivery.",
	"carrier": "Roy stained the napkins while he was carrying them.",
	"laundry": "The napkins only turned blue in Ruth's wash."
}
const DISPOSITIONS := {
	"open": "Sign a correction for the licensing board.",
	"private": "Give Ruth the discrepancy to settle with the Palace privately.",
	"hold": "Leave the notes with Ruth and file nothing."
}

static func record(game) -> Dictionary:
	return game.circuit_file().get(KEY,{}) if game.Ninth.active(game) else {}

static func current(game) -> bool:
	if not game.Ninth.active(game): return false
	return not record(game).is_empty() or (game.statements.record(game,"ruth_dyer").is_empty() and "ruth_dyer" not in game.circuit_file().get("spoken_leads",[]))

static func carrier_available(game) -> bool:
	return game.at_night_post(CARRIER,SITE) and not game.Social.refuses(game,CARRIER)

static func prompt(game,actor: String) -> Array:
	if game.match_in_progress(): return []
	return action_at(game,actor,game.venue().id)

static func action_at(game,actor: String,site: String) -> Array:
	if site != SITE or game.state.get("practice",false) or not current(game): return []
	if not game.patron_available(actor) or not game.at_night_post(actor,SITE) or not game.NightRoster.busy(game,actor,SITE).is_empty() or game.Social.refuses(game,actor): return []
	if game.progress(game.state.color).get("journal_choices",{}).get("abandoned",{}).has(KEY): return []
	var file := record(game)
	if file.is_empty():
		if actor == OWNER and game.Ninth.record(game).get("palace_conversations",{}).has(OWNER): return ["opening","Is the laundry still taking in Palace work?"]
		return []
	if file.has("disposition"):
		if actor == OWNER and game.apartment().night > file.night: return ["after","Did the licence come through?"]
		return []
	if actor == CARRIER:
		if not file.has("despatch"): return ["despatch","What did you sign for in bag 41?"]
		if file.has("order") and not file.has("amendment"): return ["amendment","Bag 41 was ordered in indigo. Why does your slip say white?"]
	if actor == BARMAN:
		if not file.has("despatch") and not carrier_available(game): return ["fallback","May I see the despatch copy for bag 41?"]
		if file.has("despatch") and not file.has("order"): return ["order","Does the Palace have an order for the six napkins?"]
	if actor == OWNER and file.has("order") and game.apartment().night > file.order_night:
		return ["report","Give Ruth your account of the blue napkins."]
	return []

static func exchange(game,actor: String, action: String) -> String:
	var offered := prompt(game,actor)
	if offered.is_empty() or offered[0] != action: return ""
	var prior := record(game)
	if action == "after": return prior.outcome
	var file := prior.duplicate(true)
	var line := ""
	match action:
		"opening":
			line = RUTH
			file.intake = line
		"despatch","fallback":
			line = FALLBACK if action == "fallback" else (ROY if game.relationship_value(actor) >= 5 else ROY_GUARDED)
			file.despatch = [actor,line]
		"order":
			line = ORDER
			file.order = line
			file.order_night = game.apartment().night
		"amendment":
			line = ROY_AMENDMENT
			file.amendment = line
	if line.is_empty(): return ""
	var knowledge: Dictionary = game.Ninth.Knowledge.book(game).duplicate(true)
	game.circuit_file()[KEY] = file
	if action == "order": game.Ninth.Knowledge.receive(game,KNOWLEDGE,BARMAN,"dated exhibition order and matching intake ticket","player","observed")
	if game.save() == OK: return line
	if prior.is_empty(): game.circuit_file().erase(KEY)
	else: game.circuit_file()[KEY] = prior
	game.Ninth.record(game).knowledge = knowledge
	game.capture_snapshot()
	return ""

static func submit(game, finding: String, disposition: String) -> String:
	var offered := prompt(game,OWNER)
	if offered.is_empty() or offered[0] != "report" or not FINDINGS.has(finding) or not DISPOSITIONS.has(disposition): return ""
	var previous := record(game)
	var file := previous.duplicate(true)
	var home: Dictionary = game.apartment()
	var prior_relationships: Dictionary = home.get("relationships",{}).duplicate(true)
	var prior_post: Dictionary = home.get("mail",{}).duplicate(true)
	var correct := finding == "before"
	file.merge({"finding":finding,"disposition":disposition,"night":home.night},true)
	if disposition == "hold":
		file.outcome = "The board never received the correction. Ruth let the Palace's work go and took in sheets from neighbours. She would still like to take on help when she can pay for a full week."
	elif correct and disposition == "open":
		file.outcome = "The board returned Ruth’s licence. The Palace printed a correction and Ruth hired her first washer on Monday’s round."
	elif correct:
		file.outcome = "The Palace withdrew its objection and offered work at the old rate. Ruth took the work, but kept the dated order in case they try it again."
	else:
		file.outcome = "The figures on the order did not support the account. The board left the guarantee unpaid. Ruth turned down the Palace work."
	if not correct and finding == "carrier" and disposition == "open":
		file.outcome += " The Palace took Roy off the linen deliveries before the board had its answer. He lost the extra mornings."
		file.roy_blamed = true
		game.change_relationship(CARRIER,-2)
	if correct and disposition != "hold": game.award_relationship_stage(OWNER)
	game.circuit_file()[KEY] = file
	game.Tide.note(game,"wash_ticket_result"+game.state.color,TITLE,file.outcome)
	if game.save() == OK: return file.outcome
	game.circuit_file()[KEY] = previous
	home.relationships = prior_relationships
	home.mail = prior_post
	game.capture_snapshot()
	return ""

static func notes(game) -> Array:
	var file := record(game)
	if file.is_empty(): return []
	var out := [[OWNER+" · Intake",file.intake]]
	if file.has("despatch"): out.append([file.despatch[0]+" · Despatch slip",file.despatch[1]])
	if file.has("order"): out.append([BARMAN+" · Dated order",file.order])
	if file.has("amendment"): out.append([CARRIER+" · Second account",file.amendment])
	if file.has("finding"): out.append_array([["What you reported",FINDINGS[file.finding]],["How you filed it",DISPOSITIONS[file.disposition]],["What happened next",file.outcome]])
	return out

static func brief(game) -> Dictionary:
	var file := record(game)
	var brief := {"title":TITLE,"summary":"Ruth Dyer says the Palace held up her new laundry licence over six napkins. Her intake ticket records them as already blue.","objective":"","route":"World Map → Glass Palace · People Here and the bar."}
	if file.has("finding"):
		brief.summary = file.outcome
	elif not file.has("despatch"):
		brief.objective = "Ask Roy Mott at the Palace what he wrote on the despatch slip for bag 41." if carrier_available(game) else "Ask Conrad Silk at the Palace bar to let you read the carrier’s despatch slip for bag 41."
	elif not file.has("order"):
		brief.objective = "Roy’s slip calls the napkins white. Ask Conrad Silk at the Palace bar to check the exhibition order."
	elif game.apartment().night <= file.order_night:
		brief.objective = "Conrad’s order and the despatch slip use the same bag number. You can ask Roy why he wrote white. Ruth can meet you on a later opening night at the Glass Palace (%s)." % game.Week.hours(SITE)
	else:
		brief.objective = "Speak to Ruth Dyer at the Glass Palace about the despatch slip and order. She wants to know what you think happened and whether to report it."
		if game.Social.refuses(game,OWNER):
			brief.objective = "Ruth will not hear your account while she refuses to speak with you. Keep both records until you can speak with her again."
		elif not game.at_night_post(OWNER,SITE):
			brief.objective = "Ruth is already committed elsewhere tonight. Return to the Glass Palace on a later opening night (%s) to discuss the two accounts." % game.Week.hours(SITE)
	return brief
