extends RefCounted

const KEY := "investigation/ringside_count"
const TITLE := "The count at ringside"
const IDA := "Ida Knuckles"
const IVY := "Ivy Ames"
const VI := "Vi Croft"
const HOME := "boiler"
const RAIL := "billiards"

const OPENING := "I was in the boy’s corner. I heard a bell before his knee hit the boards. The promoter says the official bell came after. He took the doctor’s fee out of the boy’s purse as well, and now the boy needs a licence to fight again. Ivy Ames carried towels that night. Ask her what she saw before you tell her what I heard."
const IVY_ACCOUNT := "I came in with the towels when the handbell rang in the practice room. The boy was still standing. I put the towels on the corner stool and watched him fall. Then the timekeeper rang the big bell. I called for the doctor. Nobody came down to the ring."
const IVY_COPY := "Ivy left her signed count for the pay desk. ‘Handbell in the practice room. Novice fell while I was at the corner stool. Main bell after fall. Called for doctor. No reply.’ Vi lets you copy it without speaking for Ivy."
const RECEIPTS := "The boxer's envelope lists a doctor’s fee against his purse. The doctor's initials are printed, not signed. The licence book records the timekeeper’s bell after the fall. Behind it are a notice cancelling the doctor’s attendance and a receipt for taking him across the river before the bout. The promoter signed both slips."
const AMENDMENT := "I took the practice bell for the main one. Ivy stood where she could see the timekeeper, and I didn't. The boy says nobody examined him there. We can still get the fee back without saying the count was crooked."
const QUESTIONS := [
	["What rang before the boxer fell?",[["official_bell","The official timekeeper’s bell."],["no_bell","There was no bell before he fell."],["practice_bell","The handbell in the practice room."]],"practice_bell"],
	["Who entered the doctor’s fee on the purse account?",[["ivy","Ivy Ames."],["promoter","The promoter."],["doctor","The doctor himself after he examined the boy."]],"promoter"],
	["What does the evidence show about the ringside doctor?",[["absent","He had already left and did not examine the novice."],["corner","He watched from the corner stool."],["examined","He arrived after the official bell and treated the novice at ringside."]],"absent"]
]
const EARLIER_ANSWERS := [["practice_bell","official_bell","no_bell"],["promoter","ivy","doctor"],["absent","corner","examined"]]
const FILE_OPTIONS := ["Lodge a public account with the licensing board.","Keep the papers private and ask for the fee back.","Give Ida the papers and leave the bout off the record."]

static func record(game) -> Dictionary:
	return game.circuit_file().get(KEY,{}) if game.Ninth.active(game) else {}

static func replaces_old_file(game) -> bool:
	if not game.Ninth.active(game): return false
	var ledger: Dictionary = game.circuit_file()
	if not record(game).is_empty(): return true
	return (game.statements.record(game,"ida").is_empty() and "ida" not in ledger.get("spoken_leads",[])
		and "ida" not in ledger.get("work_contacts",[]) and not ledger.get("journal_read",{}).has("witness/ida")
		and not ledger.get("champion_references",{}).has("ida"))

static func willing(game, actor: String) -> bool:
	return game.patron_available(actor) and not game.Social.refuses(game,actor) and not game.Household.distant(game,actor)

static func contact(game, actor: String, site: String) -> bool:
	return willing(game,actor) and game.at_night_post(actor,site) and game.NightRoster.busy(game,actor,site).is_empty()

static func prompt(game, actor: String) -> Array:
	if not game.story_available() or game.state.get("practice",false) or game.match_in_progress(): return []
	return action_at(game,actor,game.venue().id)

static func action_at(game, actor: String, site: String) -> Array:
	if actor not in [IDA,IVY,VI] or not replaces_old_file(game): return []
	if game.progress(game.state.color).get("journal_choices",{}).get("abandoned",{}).has(KEY): return []
	if (site != HOME and actor == IDA) or (site != RAIL and actor != IDA) or not contact(game,actor,site):
		return []
	var file := record(game)
	var night: int = game.apartment().night
	if file.is_empty():
		return ["opening","Ask about the count at ringside"] if actor == IDA and game.venue_reached(RAIL) else []
	if file.has("outcome"):
		if night <= file.filed_night: return []
		if actor == IDA: return ["after","Ask what became of the novice"]
		if actor == IVY and ivy_named(file) and not file.has("ivy_reply"):
			return ["ivy_reply","Ask Ivy about the ringside work"]
		return []
	if actor == IVY and night > file.first_night:
		if not file.has("ivy"): return ["ivy","Ask Ivy what she saw from the corner"]
		if not file.has("receipts") and night > file.get("ivy_night",file.first_night) and not contact(game,VI,RAIL):
			return ["docket","Ask Ivy for the clerk’s signed copies"]
	if actor == VI and night > file.first_night:
		if not file.has("ivy") and not contact(game,IVY,RAIL): return ["copy","Ask Vi for Ivy’s signed ringside copy"]
		if file.has("ivy") and not file.has("receipts"): return ["receipts","Check the doctor’s fee against the ringside book"]
	if actor == IDA and file.has("receipts") and night > file.receipt_night:
		return ["amendment","Tell Ida which bell Ivy heard"] if not file.has("amendment") else ["report","Present your account of the bout"]
	return []

static func exchange(game, actor: String, step: String) -> String:
	var option := prompt(game,actor)
	if option.is_empty() or option[0] != step: return ""
	var previous := record(game)
	if step == "after": return previous.outcome
	var file := previous.duplicate(true)
	var night: int = game.apartment().night
	var line := ""
	match step:
		"opening":
			line = "I’ve written the date under the chalk count. Take it to Ivy Ames at the Green Rail tomorrow or on her next serving shift. Vi Croft keeps the old copies behind the bar."
			file.first_night = night
		"ivy","copy":
			line = IVY_ACCOUNT if step == "ivy" else IVY_COPY
			if step == "ivy" and game.relationship_value(IVY) >= 7:
				line += " I should have written the doctor's absence straight on the notice, but I needed my next shift."
			file.ivy = ["Ivy Ames · Ringside" if step == "ivy" else "Ivy Ames · Copy held by Vi Croft",line]
			file.ivy_night = night
		"receipts","docket":
			line = RECEIPTS if step == "receipts" else "The clerk left me carbon copies, with everything I'd need if they called me again. Look at these dates before you bring my name into it. " + RECEIPTS
			file.receipts = line
			file.receipts_source = actor
			file.receipt_night = night
		"amendment":
			line = AMENDMENT
			file.amendment = line
		"ivy_reply":
			line = "I kept my shift here, but I won’t get paid to sit at ringside while they check your account. The promoter wrote that fee. I had towels in my hands. Tell the people you told before you tell me you’re sorry."
			file.ivy_reply = line
	if line.is_empty(): return ""
	game.circuit_file()[KEY] = file
	if game.save() == OK: return line
	if previous.is_empty(): game.circuit_file().erase(KEY)
	else: game.circuit_file()[KEY] = previous
	game.capture_snapshot()
	return ""

static func finding_id(index: int, id: Variant) -> String:
	if not id is int: return str(id)
	return EARLIER_ANSWERS[index][id] if id >= 0 and id < EARLIER_ANSWERS[index].size() else ""

static func ivy_named(file: Dictionary) -> bool:
	return file.get("decision",-1) == 0 and file.get("answers",[]).size() == QUESTIONS.size() and finding_id(1,file.answers[1]) == "ivy"

static func answer_text(index: int, id: Variant) -> String:
	var key := finding_id(index,id)
	for answer: Array in QUESTIONS[index][1]:
		if answer[0] == key: return answer[1]
	return ""

static func account(answers: Array) -> String:
	var lines := PackedStringArray()
	for i in answers.size():
		lines.append(answer_text(i,answers[i]))
	return " ".join(lines)

static func submit(game, answers: Array, decision: int) -> String:
	var option := prompt(game,IDA)
	if option.is_empty() or option[0] != "report" or decision < 0 or decision >= FILE_OPTIONS.size() or answers.size() != QUESTIONS.size(): return ""
	var correct := 0
	for i in answers.size():
		if not answers[i] is String or answer_text(i,answers[i]).is_empty(): return ""
		if answers[i] == QUESTIONS[i][2]: correct += 1
	var prior: Dictionary = game.profile.duplicate(true)
	var file := record(game)
	var reward: int = game.credit_reward(correct * 2)
	var outcome := ""
	match decision:
		0:
			if correct == 3:
				outcome = "The board confirms the count and strikes the false fee from the purse. The novice gets his money back and can fight with his own licensed corner. The promoter must show a signed doctor's attendance at the next weigh-in."
			else:
				outcome = "The board delays the novice's licence while it checks the disputed findings. He misses next week's paid bout. The boy asks Ida to let him read the next account before it goes out."
			if answers[1] == "ivy":
				outcome += " Ivy loses her paid ringside shift while the board checks the accusation."
				game.change_relationship(IVY,-2)
		1:
			outcome = "Ida shows the unsigned fee to the promoter without publishing the novice's name. He returns the deduction in cash. The boy keeps training while Ida applies for a licensed corner on her own." if answers[1] == "promoter" and answers[2] == "absent" else "The promoter keeps the doctor's money and no outside account is filed. Ida keeps the papers so the novice can decide whether to ask again."
		2:
			outcome = "Ida puts the records in the novice's hands. His name and the fee stay off the agenda. He asks her to teach him on Wednesday while he decides whether to return."
	if correct == 3 and decision != 2: game.award_relationship_stage(IDA)
	game.progress(game.state.color).credits += reward
	file.answers = answers.duplicate()
	file.decision = decision
	file.outcome = outcome
	file.filed_night = game.apartment().night
	file.reward = reward
	if game.save() == OK: return outcome
	game.profile = prior
	game.capture_snapshot()
	return ""

static func notes(game) -> Array:
	var file := record(game)
	if file.is_empty(): return []
	var result := [[IDA+" · Boiler Room",OPENING]]
	if file.has("ivy"): result.append(file.ivy)
	if file.has("receipts"): result.append([file.get("receipts_source",VI)+" · Signed attendance records",file.receipts])
	if file.has("amendment"): result.append([IDA+" · Second account",file.amendment])
	if file.has("outcome"):
		result.append_array([["What you reported",account(file.answers)],["What you authorised",FILE_OPTIONS[file.decision]],["What happened",file.outcome]])
	if file.has("ivy_reply"): result.append([IVY+" · After the hearing",file.ivy_reply])
	return result

static func brief(game) -> Dictionary:
	var file := record(game)
	var view := {"title":TITLE,"summary":"Ida Knuckles's novice has lost part of his purse to a doctor’s fee. Ida remembered a bell before he went down, while the scorer recorded it after the fall.","objective":"","route":"World Map → The Boiler Room and The Green Rail · Speak to the people on the floor or at the bar."}
	if file.has("outcome"):
		view.summary = file.outcome
	elif not file.has("receipts") and not willing(game,IVY) and not willing(game,VI):
		view.objective = "Ivy Ames and Vi Croft are unavailable to speak about the bout. The Green Rail account is on hold."
	elif not file.has("ivy"):
		view.objective = "On a later open night at the Green Rail (%s), ask Ivy Ames what she saw from the corner. If Ivy cannot speak to you, ask Vi Croft at the bar for her signed ringside copy." % game.Week.hours(RAIL)
	elif not file.has("receipts"):
		view.objective = "Ivy heard two bells and did not see a doctor. Ask Vi Croft at the Green Rail to compare the doctor’s fee with the signed ringside records. If Vi cannot speak to you, Ivy can bring the clerk’s copies on a later shift."
	elif game.Social.refuses(game,IDA) or not game.patron_available(IDA):
		view.objective = "Ida cannot meet you about the bout. Keep the ringside copies until she can speak to you again."
	elif not file.has("amendment"):
		view.objective = "Take the two bell accounts and the doctor's fee back to Ida Knuckles at the Boiler Room on a later shift (%s)." % game.Week.hours(HOME)
	else:
		view.objective = "Tell Ida Knuckles at the Boiler Room what you think happened and whether to file it, ask for the fee in private or leave it with the novice."
	return view
