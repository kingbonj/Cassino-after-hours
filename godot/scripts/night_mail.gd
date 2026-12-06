extends RefCounted

const LEAD := "Mae’s paper calls it a sweep. A king was still on the cloth when she laid out the cards. Find Leo Birch under People Here at the Night Mail bar. Show him the cutting and ask what he could see from the service hatch."
const DIRECTIONS := "World Map → The Night Mail → The Purser’s Cabin"
const LEGACY_HEARING := "Carry the cutting to " + DIRECTIONS + ". At the free qualifier for The Purser’s Cabin, tell the scorer what to do, then win your qualifying deal."
const HEARING := "Find Arthur Beck, the purser, between deals at the Night Mail. Speak to his portrait on the venue floor, or ask for him under People Here at the bar. Ask what the scorer could see, then give him your account."
const SCORER := "I saw the five go down and watched Mae pick up the two and the three. I looked again and all the cloth I could see was bare. I called a sweep."
const SCORER_AMENDMENT := "I wrote ‘cleared’ without asking him to lift the tray. That was my mistake. I saw the capture from my chair. I cannot sign for whatever was under his tray."
const FINDINGS := [
	["Did Mae make a legal capture?",["Yes. The two and the three make five.","No. Only the two could be taken.","No. She had to take the king as well."],0],
	["What should go in the sweep column?",["Keep the sweep. The visible cards all came off.","Strike the sweep. The king stayed on the cloth.","Strike both the capture and the sweep."],1],
	["How did the scorer decide what to enter?",["Mae had the sheet altered after the hand.","Leo told the scorer he lifted the king.","The scorer took a blocked view for an empty table."],2]
]
const BAD_RULING := {
	"publish":"The purser read your accusation on the train wireless. The scoring committee would not recognise a new result on that account. Mae lost the next press seat while they looked into it. Alice was left with the result already on the board.",
	"private":"The scorer put your account in his sealed returns. He checked the capture again, but would not sign new rematch tickets against the facts you gave him. He asked Leo to send a note explaining the delay.",
	"stand":"The published result stood. The purser copied your account onto the back of the return and put the cutting back in its clip."
}
const BAD_RULING_AFTER := {
	"publish":"Don’t expect Mae by the press bench tonight. They took her pass while her editor looks at what you told the purser.",
	"private":"I sent the scorer’s note on. It says he’ll stand by the first score. I had to read it twice to believe it.",
	"stand":"I sent Alice’s programme on. Nobody from the score desk signed it."
}
const ACTIONS := {"publish":"Challenge the published score","private":"Speak to the scorer privately","stand":"Let the printed result stand"}
const TABLE := {
	"publish":"The purser rings for silence. ‘Strike the sweep. Tie at twenty.’ He takes down the winner’s ribbon and writes both players onto tomorrow’s bill.",
	"private":"The scorer opens the returns book under the table. He cancels the sweep, initials the tie and cuts two rematch tickets. Leo slips one into each player’s coat.",
	"stand":"The scorer pins up the single winner’s ticket. Alice folds her unused rematch ribbon back onto its spool. Across the aisle the wireless boy starts reading the printed result."
}
const POST := {
	"publish":["The revised edition","Mae has circled both names in the stop-press column. ‘Alice got her rematch. They made the scorer read the correction into the microphone himself.’"],
	"private":["The original score slip","Under your door lies the scorer’s original, the king drawn beside the cancelled sweep. Leo has signed the back. ‘You kept my name off the wireless. Keep this somewhere dry.’"],
	"stand":["An unused rematch ribbon","Alice sends the narrow blue ribbon in a ticket envelope. ‘I thought my girl might like a winner’s ribbon. She says she’d sooner see me play the hand again.’"]
}

const INQUEST_RULINGS = {
	"publish":"The purser reads Alice Dyer’s name into the corrected result. The tie goes on the public board. There can be no rematch. Mae sends the correction to her family.",
	"private":"The scorer cancels the sweep and initials the tie. Leo asks him to send the amended score to Alice’s family under seal.",
	"stand":"The scorer leaves the winner’s name on the board. Leo winds Alice’s unused ribbon round its spool and writes her family’s address on the label."
}
const INQUEST_LETTERS = {
	"publish":["A family cutting","Mae encloses the correction. Alice’s family have asked for a second copy for her girl."],
	"private":["A sealed return","Leo sends a carbon of the amended score. ‘Her family have the original. I delivered it myself.’"],
	"stand":["The ribbon envelope","Leo sends the empty spool. ‘Her girl took the ribbon home. I thought you ought to know it reached her.’"]
}
const INQUEST_AFTER = {
	"publish":"Leo wipes the board around Alice’s name. ‘Her girl asked if we could leave it up through Sunday.’",
	"private":"Leo takes his cap off. ‘The family asked me what was under the tray. I told them myself. That part belongs to them.’",
	"stand":"Leo turns the wireless down. ‘When they read out that result they ought to say who can’t answer it.’"
}

static func alice_lost(game) -> bool:
	var job := book(game)
	if game.Ninth.active(game) and game.circuit_person("Alice Dyer").status in ["dead","missing","erased"]: return true
	if game.depositions().get("7","") == "record" or job.get("ruled_after_inquest",false) or job.get("family_notified",false):
		return true
	# The cutting travels between circuits. Leo remembers a letter already delivered to the family.
	var letter: Array = game.apartment().mail.get("purser_cutting",[])
	var choice: String = job.get("choice","")
	return INQUEST_LETTERS.has(choice) and letter == INQUEST_LETTERS[choice]

static func filed_result(game) -> String:
	var job := book(game)
	if job.has("result_text"): return job.result_text
	# Older filings do not date the ruling relative to the crossing.
	if alice_lost(game): return ACTIONS[job.choice] + " · The purser entered your ruling in the railway returns."
	return TABLE[job.choice]

static func leos_account(game) -> String:
	var job := book(game)
	if not job.get("settled",false): return job.get("leo_statement",WITNESS[job.route])
	if job.get("ruling_disputed",false):
		if job.get("mae_named",false): return BAD_RULING_AFTER.publish
		if job.get("leo_named",false): return "You said I’d called the cloth clear. I never told him that. I asked the steward to move me off the match tables."
		if job.choice == "publish": return "I heard your account over the wireless. I looked at the board when they finished. It hadn’t changed."
		return BAD_RULING_AFTER[job.choice]
	return INQUEST_AFTER[job.choice] if alice_lost(game) else AFTER[job.choice]

static func book(game) -> Dictionary:
	return game.apartment().get_or_add("night_mail_cutting",{})

static func enid_return(game) -> String:
	var plot: Dictionary = game.Ninth.record(game)
	if game.Ninth.LastCarriage.book(game).get("outcome","") == "recovered_with_crew":
		return "Len let go of the rail when Nell called out the stops. I’ve put his name against the second train. They’re two different runs."
	if game.Ninth.Knowledge.learned(game,"len/rescue","Enid Rusk"):
		match plot.choices.get("carriage",""):
			"save_len":
				if game.apartment().night > int(plot.get("chapter_nights",{}).get("carriage",0)):
					return "I signed Len in on the platform. Alice’s death is entered in the inquest return. I’ve put that with the report, where it won’t be mistaken for another name on the arrivals sheet."
				return "I signed Len in on the platform. Alice hadn’t come through when I shut the door."
			"save_alice": return "Alice sat on the platform to get her breath. The guard checked the carriages for Len that night. I kept two lines in the book because only one of them had an arrival to put down."
			"save_both": return "Two off the last carriage. I put their names on the same line so the clerk couldn’t copy one without the other."
			"leave_train": return "I signed the sheet when we shut the door. No Alice. No Len. That’s the account of the first train."
	if not plot.choices.has("carriage"):
		match plot.get("enid_message",""):
			"promise": return "I’ve kept the outside step clear. There’s room for June when they finish the count, if she makes it."
			"score": return "Any luck finding who wrote your tune? I still haven’t placed it."
	return ""

static func mae_named(game) -> bool:
	return game.Ninth.active(game) and game.apartment().get("night_mail_cutting",{}).get("mae_named",false)

static func mae_return(game) -> String:
	var job := book(game)
	if not job.get("settled",false) or game.apartment().night <= int(job.get("report_night",0)): return ""
	if job.get("mae_named",false):
		return "I paid for my own seat tonight. They took my press pass after you said I’d changed the score. If you read a correction from me you’ll know which figures I could actually check."
	if job.get("ruling_disputed",false):
		return "The scorer stood by his first tally. I keep my own correction sheet, but I can’t put a new number in it while they won’t sign the return."
	match job.get("choice",""):
		"publish": return "I marked where the new count ran in the paper. Same column as the mistake. People ought to be able to find it without buying another edition."
		"private": return "I haven’t printed a new score. The scorer put the change in his private returns. If I ever run it for the paper I’ll ask who’s willing to be quoted."
		"stand": return "They left the result on the board. I kept my cutting. If somebody asks me to print that hand again, I’ll have the king to measure it against."
	return ""

const WORK_TOPICS := {
	"Enid Rusk":["What are the porters doing about their boots?","Did the young porters get their allowance?","May I see the signed allowance?"],
	"Mae Orr":["What would you put on your own sports page?","Ask what the editor said about Mae’s column.","Ask which match Mae will cover next."],
	"Edna Spur":["Which coastal train would you take with an evening off?","Ask Edna if she caught the coastal train.","Ask what Edna brought back from her trip."]
}

static func coastal_trip(game, night: int) -> bool:
	var trip: Dictionary = game.apartment().get("night_mail_work",{}).get("Edna Spur",{})
	return trip.get("due",-1) == night

static func work_topic(game, actor: String) -> String:
	if not game.Ninth.active(game) or game.match_in_progress() or game.venue().id != "carriage" or not WORK_TOPICS.has(actor): return ""
	if not game.at_night_post(actor,"carriage") or game.Social.refuses(game,actor) or game.Household.distant(game,actor): return ""
	if actor == "Mae Orr" and mae_named(game): return ""
	var work: Dictionary = game.apartment().get("night_mail_work",{}).get(actor,{})
	if work.has("settled"): return WORK_TOPICS[actor][2]
	if work.has("started"):
		if int(game.apartment().night) > int(work.due): return WORK_TOPICS[actor][1]
		return ""
	if game.relationship_value(actor) >= 7 and game.relationship_record(actor).get("weekly_answers",{}).size() >= 2: return WORK_TOPICS[actor][0]
	return ""

static func work_conversation(game, actor: String) -> String:
	if work_topic(game,actor).is_empty(): return ""
	var ledger: Dictionary = game.apartment().get_or_add("night_mail_work",{})
	var before: Dictionary = ledger.get(actor,{})
	var day: int = game.apartment().night
	if before.has("settled"):
		match actor:
			"Enid Rusk": return "There’s the allowance and there’s every porter’s name beside it. I told the lad with the stones in his boots to leave the receipt with the foreman. We’ve got the original here."
			"Mae Orr": return "The women who keep the score at the laundry have asked me for the first sheet. I’ll see a whole match before I put anything in type."
			"Edna Spur": return "Just a ticket, in the inside pocket where I usually put the float. Nobody asked me to carry a single thing. I’m going to keep that bit of paper."
	if before.has("started"):
		ledger[actor] = before.merged({"settled":day})
	else:
		var due := day + 2
		if actor == "Edna Spur":
			due = day + posmod(3 - game.Week.weekday(day) - 1,7) + 1
			var evening: Dictionary = game.Household.evening_request(game,actor)
			if evening.get("status","") == "planned" and evening.night == due: due += 7
		ledger[actor] = {"started":day,"due":due}
	if game.save() != OK:
		if before.is_empty(): ledger.erase(actor)
		else: ledger[actor] = before
		game.capture_snapshot()
		return ""
	if before.has("started"):
		match actor:
			"Enid Rusk": return "They signed for an allowance in ink. I put the order where the young ones could read it before anybody sent for me. One lad tells me it’s the first time his name has been put down for something he’s owed."
			"Mae Orr": return "The editor gave me twelve lines a week. I told him I’d take twelve if I could choose the match. He’s going to have a hard time taking the space back once I’ve given the first lot of papers away."
			"Edna Spur": return "I caught the Thursday train. I got on with a sandwich in my coat and sat facing backwards. The water looked different every time I thought we’d left it behind. I brought my own cup back without washing anybody else’s."
	match actor:
		"Enid Rusk": return "The foreman calls the boots a private expense. I’ve sent him the receipts for what it costs to get a lame porter home. Ask me again after his office has had a couple of evenings to answer."
		"Mae Orr": return "The laundry cup, for a start. They write the results on the back of the tea tins. I’ve kept four columns blank to show the editor how much space he thinks he can’t spare. Ask me once he’s had a chance to look at it."
		"Edna Spur": return "The Thursday coast train. Long enough to see the last lamp and short enough to sleep in my own bed. I’ll pay through the window this time. I want a ticket the guard can take off me like everyone else."
	return ""

static func at_bar(game) -> bool:
	return game.story_available() and not game.state.get("practice",false) and game.venue().id == "carriage" and not book(game).has("request_closed")

static func find_route(game) -> String:
	var band: Dictionary = game.BlueNote.book(game)
	if band.get("recovered",false): return band.get("route","new")
	match game.Evening.book(game).get("choice",""):
		"warn": return "warn"
		"report": return "report"
		"follow": return "hatch"
	return "reader"

const INTRO := {
	"hatch":"The service hatch looks straight onto the luggage counter. From here you recognise the way the seller carried his bundle out under his coat. Mae draws the waiter over. ‘Leo, this passenger knows the parcels end of the train. Show them what you carried.’",
	"warn":"Marnie has folded the cutting small enough to slip inside a ticket. ‘Ask Leo what was under the tray. Quietly, for once.’",
	"report":"The porter sets his tea down. At his nod Mae unfolds the official carbon. Beside SWEEP is a neat tick. Leo sees the porter’s signature and turns his back.",
	"follow":"‘Anyone who stood at Hatch Four with my horn can sit here,’ Leon says. He shifts his chair. ‘Leo saw the whole hand. Give him a minute away from the rail.’",
	"new":"Pearl has written four beats in the margin of Mae’s cutting. ‘We were playing a break. I heard the two fall, the three fall, then a tray touch down.’",
	"reader":"Mae Orr, who sells the late edition, lays out a spare pack. ‘I won’t send a stranger after my witness on a guess. Point to the card that stayed on the cloth.’"
}
const WITNESS := {
	"hatch":"Leo takes you to the narrow space beside the hatch. ‘Stand here. From the scorer’s seat you can see my sleeve and a bare strip of cloth. From here you can see the king I covered with my tray.’",
	"warn":"Leo slides his tray aside. ‘Marnie knows what happens when they put your name in the book. I saw the king. Give the scorer a chance to open his own book.’",
	"report":"Leo straightens his cuffs. ‘You’ve got the porter’s carbon. That tick is what the scorer signed. All I’ll put my name to is this: when I lifted my tray, there was still a king beneath it.’",
	"follow":"Leo draws the compartment blind. ‘Leon trusts you. I set the tray over the king to catch a falling glass. The scorer saw bare cloth. He didn’t see my hand.’",
	"new":"Leo taps Pearl’s three sounds on his tray. ‘That last one was me. There was a king underneath. I’ve spent all evening listening to people cheer that sweep.’",
	"reader":"‘You counted what was left,’ Leo says. ‘Most people counted what went into her hand. My tray hid the king from the scorer. His pencil went down before I could lift it.’"
}

const PLATFORM = {
	"warn":"Marnie catches the service door with her heel. ‘Mae! This one let me put a bad pass away with my dignity intact. Show them your last hand. I’ll fetch Leo.’",
	"report":"The Boiler Room porter beckons you into the press compartment. ‘You brought me the false passes. Come see what a real return looks like.’ Marnie carries her tea past without stopping.",
	"follow":"Leon rests his trumpet case across two seats. ‘One’s yours. Mae’s at the bar with a pack laid out. Come see what’s got the passengers arguing.’",
	"hatch":"From the luggage hatch you recognise the turn into the service aisle. A news seller waves you over. ‘You’ve found the one spot on this train where you can see the scorer’s elbow. Come look at my cutting.’",
	"new":"Pearl taps the carriage window in three sharp beats. Through the glass she points you towards Mae and the cards spread across the bar.",
	"reader":"A cheer goes up for a twenty-one to twenty finish. By the bar a woman is dealing the last capture again. ‘Come and look. Did my paper print the right result?’"
}

# An introduction gives the player another source before they reconstruct the hand.
const SOURCES = {
	"warn":["Ask Marnie aside","‘When Leo sets a glass down he turns the tray flat against his apron. Last night he left it flat on the table. Ask him what was underneath.’"],
	"report":["Inspect the signed carbon","The porter puts his thumb on the time stamp. The scorer ticked SWEEP before the waiter signed for the empty glasses. The porter lets you compare the two entries."],
	"hatch":["Look through the hatch","From the passage the lip of Leo’s tray hides half a playing card. A passenger two seats down could swear the cloth was bare."]
}

static func salon_recollection(game) -> String:
	var job := book(game)
	if job.get("settled",false):
		if job.get("ruling_disputed",false): return "The result on the printed board stayed as it was. Leo told me the purser read a different account, but Alice’s family never got a corrected programme."
		if alice_lost(game):
			return {"publish":"They read Alice’s name over the wireless. Her girl held the set to her ear until they’d finished. Thank you for putting her mother on the board.","private":"Leo carried the corrected score to Alice’s family. Her girl showed me the envelope; she’d copied her mother’s name across it twice.","stand":"Alice’s girl tied her mother’s ribbon round her cuff. ‘At least this says she played,’ she told me."}[job.choice]
		match job.choice:
			"publish": return "My niece was at the station when they read the correction. She came home with two names on her programme. You got Alice back on the bill."
			"private": return "Alice showed me a rematch ticket on the tram. There were two tickets in her glove. Neither had a name on it. I’ve something in my own hand I’d like you to see."
			"stand": return "Alice’s little girl brought a length of blue ribbon to my sewing class. We put it along her cuff. She told me why her mother never got to play the hand again."
	match game.inquiry().get("4",""):
		"letter": return "Nell bought a stamp from me for that letter you helped her send. She’d written Len’s name so hard I could read it on the envelope underneath."
		"quiet": return "Mara said she gave you an address and it stayed between the two of you. Before I open this book, will you draw your chair a little closer?"
	return ""

static func take_cutting(game, card_id: String) -> bool:
	if not at_bar(game) or game.Social.refuses(game,"Mae Orr") or book(game).has("route") or card_id != "♦13": return false
	book(game).route = find_route(game)
	return true

static func interview(game) -> bool:
	var job := book(game)
	if not at_bar(game) or game.Social.refuses(game,"Leo Birch") or not job.has("route") or job.get("heard",false): return false
	var previous := job.duplicate(true)
	job.heard = true
	if game.Ninth.active(game):
		job.inquiry_version = 1
		job.leo_statement = WITNESS[job.route]
		if game.relationship_value("Leo Birch") <= 3:
			job.leo_statement = "I saw a king when I took my tray off. That is all. I’m not coming to the scorer’s rail with you."
		job.interview_night = int(game.apartment().night)
	if game.save() == OK: return true
	job.clear()
	job.merge(previous)
	game.capture_snapshot()
	return false

const FIVE := {"id":"♥5","rank":5,"suit":"♥"}
const FELT := [{"id":"♠2","rank":2,"suit":"♠"},{"id":"♣3","rank":3,"suit":"♣"},{"id":"♦13","rank":13,"suit":"♦"}]

static func can_reconstruct(game) -> bool:
	var job := book(game)
	return at_bar(game) and job.get("heard",false) and not job.has("choice")

static func prove_hand(game, cards: Array, assisted: bool) -> bool:
	if not can_reconstruct(game) or cards.size()!=2 or not cards.has(FELT[0]) or not cards.has(FELT[1]): return false
	if not CassinoRules.capture(FIVE,cards): return false
	var job := book(game)
	if job.has("proof"): return true
	job.proof = "with Leo" if assisted else "at the bar"
	if game.save()==OK: return true
	job.erase("proof")
	return false

static func testify(game) -> bool:
	var job := book(game)
	if job.has("request_closed") or not game.story_available() or not game.venue_reached("carriage") or not job.has("proof") or job.has("choice") or job.has("testified"): return false
	job.testified=true
	if game.save()==OK: return true
	job.erase("testified")
	return false

static func testimony(game) -> String:
	return "Give Mae the capture. Strike the sweep. Alice earned a tie." if alice_lost(game) else "Give Mae the capture. Strike the sweep. Alice earned a rematch."

static func inquiry_active(game) -> bool:
	var job := book(game)
	return game.Ninth.active(game) and job.get("inquiry_version",0) == 1 and not job.has("request_closed")

static func take_scorer_account(game, amend := false) -> String:
	var job := book(game)
	if not inquiry_active(game) or not at_bar(game) or job.has("choice") or not job.get("heard",false): return ""
	var field := "scorer_amendment" if amend else "scorer_statement"
	if job.has(field) or (amend and not job.has("scorer_statement")): return ""
	var line := SCORER_AMENDMENT if amend else SCORER
	job[field] = line
	if game.save() == OK: return line
	job.erase(field)
	game.capture_snapshot()
	return ""

static func file_findings(game, findings: Array, choice: String) -> bool:
	var job := book(game)
	if not inquiry_active(game) or not at_bar(game) or not job.has("scorer_statement") or job.has("choice") or not ACTIONS.has(choice) or findings.size() != FINDINGS.size():
		return false
	var correct := 0
	for i in FINDINGS.size():
		if not findings[i] is int or findings[i] < 0 or findings[i] >= FINDINGS[i][1].size(): return false
		if findings[i] == FINDINGS[i][2]: correct += 1
	var before := job.duplicate(true)
	var collection: Dictionary = game.progress(game.state.color)
	var credits: int = collection.credits
	var relationships: Dictionary = game.apartment().get("relationships",{}).duplicate(true)
	job.findings = findings.duplicate()
	job.factual_bonus = game.credit_reward(correct * 2)
	job.choice = choice
	job.settled = true
	job.ruled_after_inquest = alice_lost(game)
	job.ruling_disputed = correct < FINDINGS.size()
	job.mae_named = choice == "publish" and findings[2] == 0
	job.leo_named = choice == "publish" and findings[2] == 1
	job.report_night = int(game.apartment().night)
	if job.ruling_disputed:
		job.result_text = BAD_RULING[choice]
		if job.ruled_after_inquest and choice != "stand": job.result_text += " Alice’s family received the uncorrected programme."
		if job.mae_named: game.change_relationship("Mae Orr",-2)
		elif job.leo_named:
			game.change_relationship("Leo Birch",-2)
			job.result_text = "The purser read your account into the wireless. Leo denied calling a sweep. The steward moved him off match service until the committee could hear both accounts. The original score stayed on the board."
		elif choice == "publish":
			job.result_text = "The purser read your account on the wireless, but the committee would not sign a new result. The original score stayed up."
	else:
		job.result_text = INQUEST_RULINGS[choice] if job.ruled_after_inquest else TABLE[choice]
		if choice == "private": game.change_relationship("Leo Birch",1)
		if choice != "stand": game.change_relationship("Mae Orr",1)
		if job.has("proof") and choice != "stand": job.result_text += " The purser put your layout beside the correction."
	collection.credits += int(job.factual_bonus)
	if game.save() == OK: return true
	job.clear()
	job.merge(before,true)
	collection.credits = credits
	game.apartment().relationships = relationships
	game.capture_snapshot()
	return false

static func accounts(game) -> Array:
	var job := book(game)
	var entries := []
	if job.has("route"): entries.append(["Mae Orr · Published result","The late edition printed twenty-one to twenty and credited Mae with a sweep."])
	if job.get("heard",false): entries.append(["Leo Birch · What he saw",job.get("leo_statement",WITNESS[job.route])])
	if job.has("proof"): entries.append(["Your reconstruction","Mae’s five took the two and three. You left the king on the cloth."])
	if job.has("scorer_statement"): entries.append(["The scorer · First statement",job.scorer_statement])
	if job.has("scorer_amendment"): entries.append(["The scorer · Amendment",job.scorer_amendment])
	if job.has("findings"):
		var filed := PackedStringArray()
		for i in FINDINGS.size(): filed.append(FINDINGS[i][1][job.findings[i]])
		entries.append(["What you reported","\n".join(filed)])
	if job.has("choice"): entries.append(["How you filed the account",ACTIONS[job.choice]])
	if job.get("settled",false): entries.append(["What the purser entered",filed_result(game)])
	return entries

static func press_copy(game) -> String:
	var job := book(game)
	if not job.get("settled",false): return ""
	if job.get("ruling_disputed",false): return "Railway cup. The purser read an account of the disputed hand. The score board remained unchanged." if job.choice == "publish" else "Railway cup. No new official result has been posted."
	match job.choice:
		"publish": return "Railway cup correction. The purser struck the sweep in open session. The official score is twenty apiece."
		"private":
			if job.get("ruled_after_inquest", alice_lost(game)):
				return "Railway cup. The purser has sent a sealed envelope to the Dyer family. No public ruling has been posted."
			return "Railway cup. The purser issued tickets to both players. The scorer declined to give our reporter an interview."
	return "Railway cup. The published score stands at twenty-one to twenty."

static func decide(game, choice: String) -> bool:
	var job := book(game)
	if inquiry_active(game) or job.has("request_closed") or not game.story_available() or not game.venue_reached("carriage") or not job.get("heard",false) or job.has("choice") or not ACTIONS.has(choice): return false
	job.choice = choice
	return true

static func qualifier_result(game) -> String:
	var duel: Dictionary = game.state.visitor_duel
	var job := book(game)
	if duel.get("local_qualifier","") != "carriage" or not job.has("choice") or job.get("settled",false): return ""
	if game.state.result != "guest_win": return "The purser closes his book at the bell. Your cutting stays in its clip. Win another free Purser’s Cabin qualifier to have your decision entered."
	job.ruled_after_inquest = alice_lost(game)
	job.result_text = INQUEST_RULINGS[job.choice] if alice_lost(game) else TABLE[job.choice]
	if job.get("testified", false):
		match job.choice:
			"publish": job.result_text += " The scorer pins your layout beside the correction. The king sits apart from the two and three."
			"private": job.result_text += " The scorer sketches your layout on the back of his own slip. He lets you check the king before he shuts the book."
			"stand": job.result_text += " The scorer pencils the king on your cutting and hands it back. His official copy stays as printed."
	job.settled = true
	game.award_relationship_stage("Mae Orr")
	return job.result_text

static func homecoming(game) -> void:
	var job := book(game)
	if job.get("settled",false) and not game.apartment().mail.has("purser_cutting"):
		job.family_notified = alice_lost(game)
		var letter: Array = INQUEST_LETTERS[job.choice] if job.family_notified else POST[job.choice]
		if job.get("ruling_disputed",false):
			letter = ["The uncorrected programme","Leo sent the score from the original programme. He wrote on the back that the purser had heard your account and kept the result at twenty-one to twenty."]
		game.Tide.note(game,"purser_cutting",letter[0],letter[1])

static func journal(game) -> String:
	var job := book(game)
	if job.has("request_closed"): return game.Requests.local_journal(game,"mae")
	if not job.has("route"): return ""
	var account := ""
	if job.get("heard",false):
		account = "Leo said the king was beneath his tray when he lifted it. Mae’s printed result credited a sweep."
		if job.has("proof"): account += " You played Mae’s five on the two and three with Leo and left the king in place."
	if job.get("settled",false): return (account+"\n" if account != "" else "") + filed_result(game) + (" Filed in apartment post." if game.apartment().read.has("purser_cutting") else " Check the post under your door.")
	if game.story_available() and not game.venue_reached("carriage"):
		for level in range(1,game.LEVELS+1):
			if game.venue_at(level).id == "carriage":
				return "Mae’s cutting is in the ledger. The Night Mail opens at table %d on this circuit. Keep the cutting until then." % level
	if job.get("heard",false):
		if job.has("choice"): return account+"\n"+ACTIONS[job.choice]+" · Decision lodged. "+DIRECTIONS+". Win the free qualifier for The Purser’s Cabin."
		return account+"\n"+(HEARING if inquiry_active(game) else LEGACY_HEARING)+(" You can show the scorer why the king stayed on the cloth." if job.has("proof") and not job.has("testified") else "")
	if game.Social.refuses(game,"Leo Birch"):
		return "Leo Birch will no longer meet you at the bar. Keep Mae’s cutting. If Leo agrees to speak again, ask about the king under his tray."
	return LEAD

const AFTER := {
	"publish":"Leo points to the two names chalked over the bar. ‘Alice brought her girl to see them. The scorer asked me to keep the drinks off his table from here on.’",
	"private":"Leo leaves his tray on the rack and pulls out a chair for you. ‘The two tickets are gone. Both players collected. You can tell me things here, if ever you need to.’",
	"stand":"Leo collects your glass from the aisle. ‘Funny thing about a score in print. My regulars have started remembering a sweep they never saw.’"
}
