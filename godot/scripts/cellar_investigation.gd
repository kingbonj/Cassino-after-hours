extends RefCounted

const KEY := "investigation/broken_crate"
const TITLE := "Eleven good bottles"
const GIVER := "Milo Chen"
const BAR := "Ida Sill"
const CASHIER := "Cellar cashier"
const SERVER := "Dot Pike"
const SITE := "cellar"
const SUMMARY := "The brewery docked a shilling from Milo Chen’s envelope after a crate fell at the Copper Cellar. Milo asked you to find out how much was damaged and why he was charged."
const QUESTIONS := [
	["What happened to the crate?",["The young hand let go before Milo had the load.","The loading plank gave way under the crate.","The bottles were broken before the crate arrived."],1],
	["What did the fall cost the brewery?",["Twelve bottles broke.","Six bottles broke.","One bottle broke. Eleven were returned."],2],
	["Why did the foreman charge the full crate?",["He used the breakage to cover an existing stock shortage.","He thought the crate went missing on the way back.","Ida asked him to take the loss out of Milo’s pay."],0],
]
const DISPOSITIONS := {
	"public":["Sign the account for the yard committee.","The yard committee sent an answer."],
	"private":["Give the cashier your account without naming anyone publicly.","Rose sent an answer after the wage board met."],
	"withdraw":["Give Milo your account and ask him to keep it between you.","Milo kept your account out of the wages book."]
}
const OPENING := "A plank broke while I was unloading. The foreman took a shilling out of my envelope and told the lad on the other handle he could go next if he complained. I’ll show you my slips. Would you ask Ida what she saw?"
const MILO_FIRST := "It went through the plank. My hands stayed on the crate, and Alf was inside fetching a towel. I took the empties through to Ida and went back to finish the shift. The next envelope was a shilling short."
const MILO_CAUTIOUS := "The foreman took a shilling. That’s on the two slips. I won’t name the other hand he could send home. Ida was at the cellar door if you need more than that."
const IDA_FIRST := "I saw the crate on the boards. Milo was trying to pull it out by the handle. I sent eleven return bottles back that same night. No, I haven’t a receipt to show you. The carter puts forty scraps down on this counter a night."
const IDA_CAUTIOUS := "I signed for eleven empties. That’s all I’ll put my name to across an open bar. Rose has the cash copy if you want to see a signature."
const ROSE_FIRST := "I keep the cellar’s duplicate. Eleven bottles in the returned column, one in breakages. Look at the dates on these two lines. The shortage of a crate was entered the day before the plank broke. The foreman crossed it out when he added Milo’s deduction."
const ROSE_CAUTIOUS := "Milo gave you leave to see his pay, so you can see those two entries. Eleven returned, one broken. The shortage above it is dated the day before. I won’t show you anybody else’s wages."
const IDA_AMENDMENT := "I said I hadn’t a receipt. I had it folded in my purse. The foreman asked me to burn it after I signed. Look at the note he pencilled on the back. ‘Square yesterday’s case against M. Chen.’ I stopped him taking it home."
const IDA_AMENDMENT_CAUTIOUS := "That is my signature, yes. I’ve kept the carter’s copy because the foreman told me to destroy it. He wrote ‘Square yesterday’s case against M. Chen’ on the back. You may copy the words. Leave my name off anything you put on the wall."
const SERVER_FIRST := "I took the empties to the door. Ida signed for eleven and the carter gave me a copy for the till. I slipped it into Rose’s tray. She’ll have the row in the book."
const SERVER_AMENDMENT := "Rose sent me for the other copy. Ida was keeping it in her purse because the foreman told her to burn it. Look at his note. ‘Square yesterday’s case against M. Chen.’ I’m telling you what was on the slip, mind. I didn’t hear him say it."
const MILO_AMENDMENT := "Alf wasn’t inside the whole time. He’d warned the foreman about the plank, and he was holding the other handle when it broke. I told you he was fetching a towel because I thought you’d put his name in the book. You’ve seen the carter’s note now. Don’t let him pay for telling the truth."
const MILO_AMENDMENT_CAUTIOUS := "I left out the other hand. Alf had told the foreman that plank needed changing. He was at the far end of the crate when the board gave. That’s what I’m willing to put down. What you do with it is your business."

static func record(game) -> Dictionary:
	return game.circuit_file().get(KEY,{}) if game.Ninth.active(game) else {}

static func replaces_old_case(game) -> bool:
	if not game.Ninth.active(game): return false
	if not record(game).is_empty(): return true
	return game.statements.record(game,"milo").is_empty() and "milo" not in game.circuit_file().get("spoken_leads",[])

static func cooperative(game, actor: String) -> bool:
	# A private prize is credited by the existing challenge system. It helps
	# convince a witness to speak, but cannot change a fact or force a confession.
	var local: Dictionary = game.circuit_file().people.get(actor,{})
	var rank: int = game.relationship_value(actor)
	var proved: bool = game.profile.get("private_prizes",{}).has(actor)
	return rank + int(proved) + int(local.get("trust",0) >= 2) - int(local.get("suspicion",0) >= 2) >= 5 and not game.Social.refuses(game,actor)

static func prompt(game, actor: String) -> Dictionary:
	if game.match_in_progress(): return {}
	return action_at(game,actor,game.venue().id)

static func action_at(game, actor: String, site: String) -> Dictionary:
	if site != SITE or not game.Ninth.active(game) or game.state.get("practice",false): return {}
	if not game.at_night_post(actor,SITE) or not game.NightRoster.busy(game,actor,SITE).is_empty(): return {}
	var file := record(game)
	var stage: String = file.get("stage","")
	if actor == GIVER:
		if stage == "" and replaces_old_case(game) and game.progress(game.state.color).cleared >= 1:
			return {"id":"opening","question":"Why have you kept both pay slips?"}
		if stage == "milo_return":
			return {"id":"milo_return","question":"Who was holding the other end when the plank broke?"}
		if stage == "report":
			return {"id":"report","question":"Give Milo your account of the broken crate."}
		if stage == "completed" and int(game.apartment().night) > int(file.get("closed_night",0)):
			return {"id":"aftermath","question":"What happened at the next pay day?"}
	if actor == BAR and stage == "ida_first":
		return {"id":"ida_first","question":"What did you see at the loading door?"}
	if actor == BAR and stage == "ida_return":
		return {"id":"ida_return","question":"Your signature is on Rose’s duplicate. What happened to the receipt?"}
	if actor == SERVER:
		if stage == "ida_first" and game.Social.refuses(game,BAR):
			return {"id":"ida_first","question":"Could you tell me where Ida filed the bottle count?"}
		if stage == "ida_return" and game.Social.refuses(game,BAR):
			return {"id":"ida_return","question":"Did Ida keep another copy of the carter’s receipt?"}
	if actor == CASHIER and stage == "rose":
		return {"id":"rose","question":"Could you compare the breakages with Milo’s deduction?"}
	if actor == CASHIER and not say_after(game,actor).is_empty():
		return {"id":"aftermath","question":"Did the wage board let you repay Milo?"}
	return {}

static func exchange(game, actor: String, action: String) -> String:
	if prompt(game,actor).get("id","") != action: return ""
	if action == "aftermath": return say_after(game,actor)
	var candid := cooperative(game,actor)
	var before := record(game)
	var file := before.duplicate(true)
	var line := ""
	match action:
		"opening":
			line = MILO_FIRST if candid else MILO_CAUTIOUS
			file = {"stage":"ida_first","statements":[]}
		"ida_first":
			line = SERVER_FIRST if actor == SERVER else (IDA_FIRST if candid else IDA_CAUTIOUS)
			file.stage = "rose"
		"rose":
			line = ROSE_FIRST if candid else ROSE_CAUTIOUS
			file.stage = "ida_return"
		"ida_return":
			line = SERVER_AMENDMENT if actor == SERVER else (IDA_AMENDMENT if candid else IDA_AMENDMENT_CAUTIOUS)
			file.stage = "milo_return"
		"milo_return":
			line = MILO_AMENDMENT if candid else MILO_AMENDMENT_CAUTIOUS
			file.stage = "report"
		_:
			return ""
	file.statements.append({"actor":actor,"line":line,"night":int(game.apartment().night),"amends":action in ["ida_return","milo_return"]})
	return line if store(game,before,file) else ""

static func store(game, before: Dictionary, file: Dictionary) -> bool:
	var ledger: Dictionary = game.circuit_file()
	ledger[KEY] = file
	if game.save() == OK: return true
	if before.is_empty(): ledger.erase(KEY)
	else: ledger[KEY] = before
	game.capture_snapshot()
	return false

static func submit(game, findings: Array, disposition: String) -> String:
	if prompt(game,GIVER).get("id","") != "report" or not DISPOSITIONS.has(disposition) or findings.size() != QUESTIONS.size():
		return ""
	var accuracy := 0
	for i in QUESTIONS.size():
		if not findings[i] is int or findings[i] < 0 or findings[i] >= QUESTIONS[i][1].size(): return ""
		if int(findings[i]) == int(QUESTIONS[i][2]): accuracy += 1
	var before := record(game)
	var file := before.duplicate(true)
	file.findings = findings.duplicate()
	file.disposition = disposition
	file.accuracy = accuracy
	file.stage = "completed"
	file.closed_night = int(game.apartment().night)
	file.outcome = result(findings,disposition)
	var collection: Dictionary = game.progress(game.state.color)
	var previous_balance: int = collection.credits
	var previous_relationships: Dictionary = game.apartment().get("relationships",{}).duplicate(true)
	# An accurate account can pay even when it is kept private. A named
	# accusation changes who works the loading shift independently of accuracy.
	file.bonus = game.credit_reward(accuracy * 2)
	collection.credits += int(file.bonus)
	var named := named_worker(file)
	if named == "Alf Wick":
		game.change_relationship(GIVER,-2)
		game.change_relationship("Alf Wick",-2)
	elif named == BAR:
		game.change_relationship(BAR,-2)
	elif disposition != "withdraw" and findings[0] == 1:
		game.change_relationship(GIVER,1)
	if store(game,before,file):
		return file.outcome + (" Milo passed you %d credits for the parts you could document." % file.bonus if file.bonus > 0 else "")
	collection.credits = previous_balance
	game.apartment().relationships = previous_relationships
	game.capture_snapshot()
	return ""

static func named_worker(file: Dictionary) -> String:
	if file.get("disposition","") != "public": return ""
	var findings: Array = file.get("findings",[])
	if findings.size() != QUESTIONS.size(): return ""
	if findings[0] == 0: return "Alf Wick"
	if findings[2] == 2: return BAR
	return ""

static func result(findings: Array, disposition: String) -> String:
	match disposition:
		"withdraw":
			return "I’ve kept my envelope and Alf has kept his shift. The foreman’s name never went up and the shilling is still in his book. Next time the carrier comes, I’ll ask Ida to count with me at the door."
		"private":
			if private_repaid(findings):
				return "Rose won back the price of eleven bottles by balancing them against the returns. She made them pay it in coins. The foreman still works there and Alf’s name stayed off the board."
			return "Rose could only move the amount she could certify from your account. Nothing went back in the envelope. She did make them count returns at the door from now on."
	if findings[0] == 0:
		return "The committee called it mishandling and took Alf off Friday unloading. He learned from the board. You’d better leave him to hear it from me."
	if findings[2] == 2:
		return "They put Ida’s name on the board. She has refused to handle the brewery’s empties since. The man who docked my pay is still signing the book."
	if findings[0] == 1 and findings[1] == 2 and findings[2] == 0:
		return "The committee put all twelve places on the docket and made the foreman read each line. I got my shilling back. The yard clerk signs breakages now, and Alf is fitting the new plank."
	return "The committee replaced the plank, but your account gave them no grounds to change the deduction. The foreman still decides what comes out of an envelope."

static func private_repaid(findings: Array) -> bool:
	return findings[1] == 2 and findings[2] == 0

static func brief(game) -> Dictionary:
	var file := record(game)
	var objective: String = {
		"ida_first":"Ask Ida Sill at the Copper Cellar bar what she saw at the loading door.",
		"rose":"Find Rose Ellis at the Copper Cellar between deals. Ask her to compare Ida’s count with Milo’s deduction.",
		"ida_return":"Show Ida Sill the discrepancy in Rose’s duplicate at the Copper Cellar bar.",
		"milo_return":"Ask Milo Chen at the Copper Cellar who was holding the other end of the crate.",
		"report":"Find Milo Chen at the Copper Cellar and give him your account of what happened."
	}.get(file.get("stage",""),"")
	if game.Social.refuses(game,BAR) and file.get("stage","") in ["ida_first","ida_return"]:
		objective = "Ida won’t discuss the crate with you. Ask Dot Pike at the Copper Cellar for the carter’s copy."
	var directions := ""
	if not objective.is_empty():
		directions = "Copper Cellar · Visit Bar. You can find Rose under People Here between deals. Milo usually visits Monday, Tuesday and Saturday."
	return {"title":TITLE,"summary":SUMMARY,"objective":objective,"route":directions}

static func say_after(game, actor: String) -> String:
	var file := record(game)
	if file.get("stage","") != "completed" or int(game.apartment().night) <= int(file.closed_night): return ""
	if actor == GIVER:
		if file.disposition == "withdraw": return "I still have the shilling written down. Alf’s on the Friday round and I’d like to keep him there. I asked Ida to count the returns with me this week."
		if file.disposition == "private":
			return "Rose paid me in coins where the foreman couldn’t see. It’s in the bicycle tin now. There’s enough for a tyre if I find a frame." if private_repaid(file.findings) else "Rose’s new count is fair. I still came home short, so the bicycle tin will have to wait."
		match named_worker(file):
			"Alf Wick": return "Alf used to leave my cloth on the handle. Now I fetch it myself. I was going to ask what he meant by that, but I think I know."
			BAR: return "Ida leaves the returns by the door for the carter now. I still take the shilling short. I’d rather we’d got the man who took it."
		if file.findings == [1,2,0]: return "Alf put the new plank down on Friday. I carried the returns over it one at a time. There’ll be no squeezing twelve bottles onto that old board again."
		return "They’ve replaced the plank. I’m glad of that when I carry the empties. I still came home a shilling short."
	if actor == CASHIER and file.disposition == "private":
		return "I paid Milo from the returned bottles and entered it against the duplicate. If anyone asks at the bar, tell them the cash book is shut." if private_repaid(file.findings) else "I entered the new count for the carter. I could sign that much. There wasn’t enough in the papers to authorise a payment."
	if actor != named_worker(file): return ""
	if actor == BAR:
		return "I’ve left the crates for the brewery man. He can find his own twelve bottles. I’m here to pour."
	if actor == "Alf Wick":
		return "They took Friday off my round. I saw my name in the yard book before I heard it from you. What was I meant to do with a plank that had already gone?"
	return ""

static func notes(game) -> Array:
	var file := record(game)
	var entries := []
	for statement: Dictionary in file.get("statements",[]):
		var name: String = "Rose Ellis" if statement.actor == CASHIER else statement.actor
		entries.append([name + (" · Amendment" if statement.amends else " · Statement") + " · Night %d" % statement.night,statement.line])
	if file.has("disposition"):
		var choices := PackedStringArray()
		for i in QUESTIONS.size(): choices.append(QUESTIONS[i][1][file.findings[i]])
		entries.append(["Your final account","\n".join(choices)])
		entries.append(["What you did with the account",DISPOSITIONS[file.disposition][0]])
		entries.append(["What happened next",file.outcome])
	return entries
