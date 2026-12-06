extends RefCounted

# Each column follows a different line of questioning. The next speaker answers
# the last question even when the player changes tack halfway through.
const EVENTS = {
	"kitchen": {
		"title":"Who paid for Thursday?", "actors":["mara","nell"],
		"opening":"Someone has left six spoons in the washing-up bowl and a cheque for seven suppers. Your guide dries a spoon on a sleeve. “The seventh one bothers me. Have a look at the back before we send it downstairs.”",
		"questions":[["Who ate the seventh supper?","Who countersigned the cheque?"],["Did the cook know about the deduction?","Did anyone see the money change hands?"],["Send the kitchen copy to Mara.","Ask Nell to trace the money at the Cellar."]],
		"answers":[["“Nobody. The seventh was for the pot. Coal, onions, the girl who scrubbed it. They gave her meal a man's name because the relief fund wouldn't pay staff.”","“A collecting steward. Look at the grease mark. He put the cheque down on a hot plate to get a free hand for his pen.”"],["“The cook saved the potato skins for the scullery fire. She thought the cheque bought another sack. Nobody told her it paid the girl in the kitchen.”","“Nell took a saucer round after the last hand. People put their tram fare on it. The steward waited for the saucer before he signed.”"],["Mara folds the account inside the recipe book. She leaves the seventh place on the list and writes ‘washing up’ beside it.","Nell puts the cheque beside her blue tally. She asks who walked home after the game and starts taking down their names."]]},
	"raid": {
		"title":"What the raiders left behind", "actors":["ellis","suri"],
		"opening":"The street edition lies open on the kitchen table. Under the sports headline somebody has pencilled ROBBERY and put a question mark beside it. Your guide empties a little twist of paper. Three coins land beside the headline. “I picked those up off the Lantern floor. Funny robbery.”",
		"questions":[["Where on the floor?","What did they touch first?"],["Would the porter recognise the drawer?","Who first called it a robbery?"],["Give Ellis the sketch of the drawer.","Send the correction to Suri at the press."]],
		"answers":[["“Under the near chair. One was still spinning. Whoever knocked the tray down stepped straight over it to reach the desk.”","“Not the till. A woman put her thumb in the little brass label holder on the second drawer. Didn't even read the first.”"],["“He oils the runners. Look at his sketch. The drawers swap over when the bar changes shift. Somebody knew whose watch it was.”","“A spectator out back. The copy boy asked if he saw money taken. He hadn’t. The editor struck the word before they ran the extra.”"],["Ellis puts the sketch in his door book. He will compare the shift marks with you at the table.","Suri sets a smaller heading for the late edition. Under the word ‘papers’ she leaves room for the name of the stolen sheet."]]},
	"guarantee": {
		"title":"The name under the signature", "actors":["ruth_dyer","vane"],
		"opening":"There is a square of clean cloth on the table. Ruth wrapped the receipt in it so the seal wouldn't rub off. Your guide unfolds it. “There are two places for a signature. Only one for an address. Who gets the bill?”",
		"questions":[["Read the address from the cloth.","What did the registrar charge for filing?"],["Who would recognise the laundry mark?","Could the receipt establish who was in the room?"],["Send Ruth the address tracing.","Send Elias the registrar's counterfoil."]],
		"answers":[["“The blue runs backwards here. Lay it against the window. That's a wash-house number, not the Vane house on the hill.”","“A shilling. Somebody paid in twelve separate pennies. A man with a medal in his pocket stood there while the clerk counted every one.”"],["“Ruth could tell you the shift from the knot. See how she leaves one tail long? That's for undoing with wet fingers.”","“The clerk wrote the order in which people stood up. Whatever they said afterwards, we have the order in their own hands.”"],["Ruth gets the tracing with the cloth. She offers to show you how the laundry tallies a debt when the payer gives a different name.","The counterfoil goes into Elias's file. Beside the family guarantee there is now a record of who stood at the desk."]]},
	"hearing": {
		"title":"After the gallery emptied", "actors":["palace_clerk","len"],
		"opening":"The gallery has emptied. Your guide brings home the blotting pad from the reporters' bench. The pressure marks are deeper than the ink. “The ruling's on the wireless. These are the questions that didn't get read.”",
		"questions":[["What did the back row want to know?","What did the scorer leave in the margin?"],["Which questions could someone still answer?","Can the margin go in the permanent record?"],["File the gallery questions with the clerk’s papers.","File the margin with Len’s scoring sheets."]],
		"answers":[["“What time the wages office opens. Can a widow collect for her husband. Whether a kitchen receipt counts if the cook couldn't sign. Nobody asked who won.”","“Little strokes, one each time a witness had to speak up. Half the back benches couldn't hear a word.”"],["“This one about the duplicate receipt has a return address. Somebody wrote it big enough to read even after the ink ran.”","“Fold it round the sheets, writing out. The next person who opens the file will see what the people at the back could hear.”"],["The questions go into the clerk's papers with their return addresses intact. There is a second place to look when the printed minutes run out.","The scorer's sheets go back with the margin folded round them. A line of small strokes now sits beside the winning totals."]]}
}

const EXHIBITS = {
	"kitchen":["chair","otto",["Would the seventh supper leave a seated signature?","Try the steward's mark against the scorer's impression.","Send Otto the chair impression with the unsigned rota."],["Your guide lays the roll on the chair. Six places sink into the carbon. Beside the seventh there is only a nib mark.","The steward signed standing up. On the back of the roll is the dealer's Sunday rota, used as scrap paper. The two marks line up.","The pension file gets the impression and the rota. Otto can now challenge the entry for that Sunday."]],
	"raid":["carbon","ellis",["Part the leaves of the porter’s blotter. Which one goes wet?","Try the blotter from the drawer against the two addresses.","Enter the damp address in Ellis's door book."],["The top leaf stays flat. A blue corner curls on the leaf underneath. The missing receipt was damp when it went into the drawer.","A rectangle of damp comes up on the blotter. Inside it are the letters E and NT. Service entrance. The street door was a diversion.","Ellis gets the service-entrance tracing. It gives him grounds to challenge the extra Thursday in the door book."]],
	"guarantee":["tally","ruth_dyer",["Blot the guarantee against the wash ticket. Where does the water go?","Lift the cloth before the mark dries. Which column did it touch?","File the transferred mark with Ruth's wash ticket."],["Your guide puts a saucer under the cloth. The water collects under the wash number. The Palace stamp stays quite dry.","A blue edge comes away on the debit column. Somebody passed the liability downstairs before the hearing began.","The blue edge and Ruth's original now share a file. She can dispute the debit without asking Elias to speak for her."]],
	"hearing":["reflection","palace_clerk",["Turn the blotting pad against the Winter negative. Which bench stays empty?","Turn the print back. Is the clerk's cuff mark still there?","Put both impressions in the clerk's file."],["Only the scorer's bench disappears. The pen strokes stay where they were, hanging in the white of the page.","There are two cuffs in the glass and only one mark on the pad. Your guide traces the dry one in pencil before the light changes.","The clerk's file receives the tracing beside the actual cuff impression. The discrepancy can be raised on the record."]]
}

const NOTES = {
	"kitchen": "I kept the kitchen cheque. I'd like to go through the numbers with you.",
	"raid": "I picked something up off the Lantern floor. Let's compare it with the newspaper before it gets filed away.",
	"guarantee": "Ruth let me make a copy of the receipt. I'd like your help reading the address.",
	"hearing": "I brought back the reporters' blotter. Some of the gallery's questions never made it into the minutes."
}

static func post_key(game, id: String) -> String:
	return "guide_case_%s_%s" % [game.state.color,id]

static func sync_home_post(game) -> bool:
	var home: Dictionary = game.apartment()
	var who: String = game.Company.guide(game)
	var changed := false
	var pending_topic := pending(game)
	for id: String in EVENTS:
		if not unlocked(game,id): continue
		var key := post_key(game,id)
		if home.mail.has(key): continue
		home.mail[key] = [who+" · "+EVENTS[id].title, NOTES[id]]
		if id == pending_topic and int(home.get("guide_call",{}).get("night",-1)) < home.night:
			schedule_visit(game)
		changed = true
	for page in game.circuit_file().get("night_copy",{}):
		var key := "night_copy_%s_%s" % [game.state.color,page]
		if home.mail.has(key): continue
		home.mail[key] = ["Night Copy · Table "+str(page),game.circuit_file().night_copy[page]]
		if game.circuit_file().get("copy_read",{}).has(str(page)): home.read[key] = true
		changed = true
	return changed

static func schedule_visit(game) -> bool:
	var actor: String = game.Company.guide_actor(game)
	if actor.is_empty() or not game.Company.can_visit_home(game,actor): return false
	var home: Dictionary = game.apartment()
	home.guide_call = {"actor":actor,"night":home.night+1}
	return true

static func questions(game, id: String, step: int) -> Array:
	var answers: Array = EVENTS[id].questions[step].duplicate()
	if game.statements.learned(game,EXHIBITS[id][0]): answers.append(EXHIBITS[id][2][step])
	return answers

static func line(id: String, step: int, pick: int, reply: bool) -> String:
	if pick == 2: return EXHIBITS[id][3 if reply else 2][step]
	return EVENTS[id]["answers" if reply else "questions"][step][pick]

static func unlocked(game, id: String) -> bool:
	if not game.story_available(): return false
	if game.Ninth.active(game): return false
	match id:
		"kitchen": return game.inquiry().has("4")
		"raid": return game.apartment().has("lantern_raid_night") and game.venue_reached("speakeasy")
		"guarantee": return game.vane_record().has("fate")
		"hearing": return game.inquiry().has("12")
	return false

static func opening(game,id: String) -> String:
	var context := ""
	match id:
		"kitchen":
			context = "The letter has gone. Nell kept the stamp counterfoil in case Len writes back." if game.inquiry().get("4") == "letter" else "There is no address on Nell's copy. Your guide leaves the corner of the page folded over."
		"raid":
			context = ["Someone has written ‘Ask Sylvie’ on the edge of the clipping.",
				"Beside Sylvie’s name your guide has pencilled ‘half-fare, stamped six’. There’s space for the conductor’s answer.",
				"The conductor’s tracing lies across the clipping. Your guide circles the Counting Room address.",
				"Silas's dispatch number is already in your book. This clipping is about the people who were in the room."][int(game.apartment().get("lantern_inquiry",0))]
		"guarantee":
			context = game.Narrative.VANE_FATES.get(game.vane_record().get("fate",""),"")
		"hearing":
			context = game.Narrative.DECISIONS[12][game.inquiry()["12"]][1]
	return context + "\n\n" + EVENTS[id].opening

static func pending(game) -> String:
	var newest := EVENTS.keys()
	newest.reverse()
	for id in newest:
		if unlocked(game,id) and game.circuit_file().get("guide_talks",{}).get(id,[]).size() < 3: return id
	return ""

static func answer(game, id: String, step: int, pick: int) -> bool:
	if not unlocked(game,id) or step < 0 or step >= 3 or pick < 0 or pick >= questions(game,id,step).size(): return false
	var file: Dictionary = game.circuit_file()
	var talks: Dictionary = file.get_or_add("guide_talks",{})
	var history: Array = talks.get_or_add(id,[])
	if history.size() != step: return false
	history.append(pick)
	var contacts: Array = file.get_or_add("work_contacts",[])
	var actor: String = EXHIBITS[id][1] if pick == 2 else EVENTS[id].actors[pick]
	var added := step == 2 and not contacts.has(actor)
	if added: contacts.append(actor)
	if game.save() == OK: return true
	history.pop_back()
	if added: contacts.erase(actor)
	return false
