extends RefCounted

const TITLE := "The patient in Ward Seven"
const INTERVIEW := "Ask when the patient first requested privacy"
const REGISTER := "Read the admissions copies"
const CONFRONT := "Ask the nurse to put both dates to Harrow"
const REPORT := "Compare the accounts with the nurse"

const PATIENT := "On Friday I told the nurse I could manage the ordinary rounds, but no more visitors in the evening. On Saturday two strangers came in with Dr Harrow. He asked me to describe the operation again. I couldn't remember their names. I don't want my first answer on the way into the ward to keep paying for that."
const NURSE := "The Friday nurse signed that request after rounds. The patient told me I could show the board when it was written. If you want to check whether the doctor's visitors came before or after, the admissions clerk has set the copies by the visitors' book."
const REGISTER_COPY := "Thursday, admission: patient consents to ward treatment. Friday, 8.10 pm: no evening visitors, at patient's request, signed by nurse on rounds. Saturday, 7.25 pm: two visitors admitted for an evening interview, signed A. Harrow. An earlier copy of the Saturday line says 'general permission on admission'."
const HARROW_REPLY := "I brought the visitors. I treated consent on admission as permission to ask again. That was my decision, rather than the nurse’s. I believed another listener might recognise the patient's account. The patient has asked me to stop, and I will await the board's instruction."
const QUESTIONS := [
	["What did the patient withdraw on Friday?",[["all_care","Permission for all medical care."],["evening_visits","Permission for evening visitors and interviews."],["no_objection","Nothing. The patient first objected after the second visit."]],"evening_visits"],
	["Who signed in the two visitors on Saturday?",[["clerk","The admissions clerk."],["nurse","The nurse on rounds."],["harrow","Dr Harrow."]],"harrow"],
	["What did the Thursday form actually permit?",[["ordinary_treatment","Ordinary ward treatment."],["private_interviews","Private interviews with any visitors Harrow brought."],["transfer","A transfer to another ward."]],"ordinary_treatment"]
]
const EARLIER_ANSWERS := [["evening_visits","all_care","no_objection"],["harrow","nurse","clerk"],["ordinary_treatment","private_interviews","transfer"]]
const DISPOSITIONS := ["Give the patient's account to the board.","Help the patient change wards in private."]

static func record(game) -> Dictionary:
	return game.Ninth.record(game).get("ward_case",{})

static func replaces_old_file(game) -> bool:
	if not game.Ninth.active(game): return false
	var ledger: Dictionary = game.circuit_file()
	return game.statements.record(game,"juno").is_empty() and "juno" not in ledger.get("spoken_leads",[])

static func begin(game, nurse: String) -> void:
	game.Ninth.record(game).ward_case = {"source":nurse}

static func open_case(game) -> bool:
	var plot: Dictionary = game.Ninth.record(game)
	return not record(game).is_empty() and not plot.get("ward_withdrawn",false) and not plot.get("town",{}).has("ward")

static func action(game) -> String:
	if not open_case(game) or not game.Ninth.town_event_available(game,"ward"): return ""
	var file := record(game)
	var night: int = game.apartment().night
	if not file.has("interview"):
		return INTERVIEW if night > game.Ninth.record(game).ward_visit else ""
	if not file.has("register") or night <= file.register_night: return ""
	return REPORT

static func records_available(game) -> bool:
	var file := record(game)
	return open_case(game) and game.Town.open(game,"ward") and file.has("interview") and not file.has("register") and game.apartment().night > file.interview_night

static func confrontation_available(game) -> bool:
	var file := record(game)
	return action(game) == REPORT and not file.has("harrow_request") and game.patron_available("Dr Alistair Harrow")

static func response_available(game) -> bool:
	var file := record(game)
	return action(game) == REPORT and file.has("harrow_request") and not file.has("harrow") and game.apartment().night > file.harrow_request and game.patron_available("Dr Alistair Harrow")

static func exchange(game, step: String) -> String:
	var nurse: String = game.Town.host(game,"ward")
	var file := record(game)
	var before := file.duplicate(true)
	var night: int = game.apartment().night
	var line := ""
	match step:
		"interview":
			if action(game) != INTERVIEW: return ""
			line = NURSE
			if game.relationship_value(nurse) >= 8:
				line += " I should have asked at handover who signed them in. I was afraid they'd take me off this ward."
			file.interview = [PATIENT,line,nurse]
			file.interview_night = night
		"register":
			if not records_available(game): return ""
			line = REGISTER_COPY
			file.register = line
			file.register_night = night
		"confront":
			if not confrontation_available(game): return ""
			line = "The nurse detaches the dated admissions copy from your notes. “I'll give him the dates and leave the patient's name on the ward copy. Ask me for his reply on my next shift if you want one before you decide.”"
			file.harrow_request = night
		"response":
			if not response_available(game): return ""
			line = HARROW_REPLY
			file.harrow = line
	if line.is_empty(): return ""
	if game.save() == OK: return line
	game.Ninth.record(game).ward_case = before
	game.capture_snapshot()
	return ""

static func submit(game, answers: Array[String], disposition: int) -> String:
	if action(game) != REPORT or disposition not in [0,1] or answers.size() != QUESTIONS.size(): return ""
	var correct := 0
	for i in answers.size():
		if answer_text(i,answers[i]).is_empty(): return ""
		if answers[i] == QUESTIONS[i][2]: correct += 1
	var previous: Dictionary = game.profile.duplicate(true)
	var nurse: String = game.Town.host(game,"ward")
	var file := record(game)
	file.findings = answers.duplicate()
	if not game.Ninth.settle_town_event(game,"ward",disposition):
		game.profile = previous
		return ""
	var reward: int = game.credit_reward(correct)
	file.reward = reward
	game.progress(game.state.color).credits += reward
	var outcome := ""
	if disposition == 0:
		if correct == QUESTIONS.size():
			outcome = "The board matches the objection and visitor signatures to the dates in the admissions book. Harrow is barred from arranging private interviews on this ward. The patient remains under ordinary care and chooses who may visit."
		else:
			outcome = "The board files the patient's objection but asks the ward to resubmit the disputed parts of your account. Harrow keeps his ordinary rounds. The patient asks to see only visitors they name themselves until a further hearing."
		if answers[1] == "nurse":
			outcome += " The clerk takes " + nurse + " off the admissions desk while they check who signed in the visitors."
			game.change_relationship(nurse,-2)
	elif answers[0] == "all_care":
		outcome = "The receiving nurse spots the mistake about ordinary treatment. She checks with the patient before signing the transfer. They choose to move and write their own instructions for the new ward."
	else:
		outcome = "The receiving nurse reads the transfer back to the patient before they sign. Nobody sends the interview papers with them. On their first evening in the new ward, they ask for the sports page."
	file.outcome = outcome
	if game.save() == OK: return outcome
	game.profile = previous
	game.capture_snapshot()
	return ""

static func notes(game) -> Array:
	var file := record(game)
	if file.is_empty(): return []
	var out := [[str(file.source)+" · Ward Seven","A patient asked for help making a complaint about Harrow’s evening interviews. The nurse also showed you the death notice of Mrs Harrow, whom you saw helping with the trays."]]
	if file.has("interview"):
		out.append_array([["Patient · First account",file.interview[0]],[str(file.interview[2])+" · Rounds",file.interview[1]]])
	if file.has("register"): out.append(["Admissions clerk · Dated copies",file.register])
	if file.has("harrow_request"): out.append(["Question sent to Harrow","The nurse sent the admissions dates to Harrow and kept the patient’s name on the ward copy."])
	if file.has("harrow"): out.append(["Dr Alistair Harrow · Written reply",file.harrow])
	if file.has("outcome"):
		var decision: int = game.Ninth.record(game).town.ward
		out.append_array([["What you reported",findings_text(file.findings)],["Your decision",DISPOSITIONS[decision]],["What happened",file.outcome]])
	return out

static func answer_text(index: int, id: Variant) -> String:
	if id is int:
		if id < 0 or id >= EARLIER_ANSWERS[index].size(): return ""
		id = EARLIER_ANSWERS[index][id]
	for answer: Array in QUESTIONS[index][1]:
		if answer[0] == id: return answer[1]
	return ""

static func findings_text(answers: Array) -> String:
	var account := PackedStringArray()
	for i in answers.size():
		account.append(answer_text(i,answers[i]))
	return " ".join(account)

static func objective(game) -> String:
	var file := record(game)
	var nurse: String = game.Town.host(game,"ward")
	var hours: String = game.Town.hours("ward")
	if file.has("interview") and not file.has("register"):
		if game.apartment().night <= file.interview_night:
			return "Return to Ward Seven on a later visiting night (%s). The admissions clerk will set out the copies that cover the patient’s request and the evening visitors." % hours
		return "Read the admissions copies beside the visitors’ book at Ward Seven (%s). Check who signed in the visitors and when." % hours
	if not game.patron_available(nurse):
		return "There is no visiting date for %s. The patient's request is on hold." % nurse
	if game.Social.refuses(game,nurse) or game.relationship_value(nurse) < 6 or game.Household.distant(game,nurse):
		return "%s has asked you to leave the patient's care to the ward. Keep the notes until the nurse is willing to speak again." % nurse
	if not file.has("interview"):
		return "The patient asked for a night to think. Return to %s at Ward Seven on a later shift (%s) to ask when the unwanted visits began." % [nurse,hours]
	if not game.Town.host_present(game,"ward") or game.apartment().night <= file.register_night:
		return "Bring the patient's account and the admissions dates to %s at Ward Seven on a later shift (%s)." % [nurse,hours]
	var instruction := "Compare the patient's account with the admissions dates and tell %s what happened." % nurse
	if response_available(game): return instruction + " Harrow’s signed reply is also ready to read."
	if confrontation_available(game): return instruction + " You can ask the nurse to put the dates to Harrow before you decide what to do."
	if file.has("harrow_request") and not file.has("harrow") and game.patron_available("Dr Alistair Harrow"):
		return instruction + " The nurse can bring you Harrow’s reply on a later shift if you want to wait."
	return instruction + " Decide whether to file a complaint or help the patient transfer."

