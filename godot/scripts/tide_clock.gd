extends RefCounted

# Each row is a trail through a public table, an apartment clue, and the boss's table.
const TRAILS = [
	["boiler", "rest", "lock-in", "Mara", "sweeper", "Copper hinge",
	"The fitter wrapped a copper hinge in his time sheet. Where he should have written his hours, he wrote a bed number. Take the sheet home.",
	"In the morning you recognise Mara’s kitchen tally on the reverse. Win her closing table and leave the sheet under the till.",
	"Bring the time sheet to the Lock-In after the chairs go up. I have kept the hinge for its owner."],
	["jazz", "radio", "salon", "June", "poacher", "Enamel shell",
	"Between choruses the band plays four notes. The call letters for Circuit Wire are pencilled on your scorecard. At the apartment, tune the wireless to Circuit Wire and choose ‘Hear the band’s four notes’.",
	"June whistles the missing notes over the wireless. The announcer asks the winner at her Salon to leave a forwarding address.",
	"The last bar was my mother’s. Come back to the Salon after midnight. We shall play for what she left inside the piano."],
	["vault", "post", "host", "The Host", "controller", "Star sapphire",
	"A registered receipt lies beneath the last chip. Compare its watermark with your post at home.",
	"The receipt and the envelope bear the same Palace seal. Win the Palace title game. The service stair invitation requires the White circuit title, both earlier pieces and all nine champion inlays.",
	"The tide clock has a thirteenth hour. Take the service stair beneath the quay. Bring the hinge and the shell. I shall supply the stone."]]
const FIELD = [
	["Ubbo-Sathla","collector","The first cell divides in the glass. Each half holds a card."],
	["Shub-Niggurath","builder","Roots push up between the floorboards and lift the cut."],
	["Nyarlathotep","poacher","The messenger wears the face of the clerk who admitted you."],
	["Yog-Sothoth","controller","Every door opens onto this same deal, a moment later."],
	["Cthulhu","sweeper","The harbour rises. Across the water something lifts its head."],
	["Azathoth","hunter","The pipes stop for the space of one deal. Keep the city inside that silence."]]
const NINTH_SEEN := [
	"The glass divides a cell. For a moment you cannot tell which side of it your thoughts came from.",
	"Roots lift the table. New growth covers the chairs faster than anyone can pull them out.",
	"The clerk’s face asks what you would give to know which of your memories happened. You have no reason to trust the answer.",
	"You see the dealer lay down the same card at three different times. Counting your own hand is the only order you can recover.",
	"A thought arrives in your own voice. You can’t remember deciding to think it. You put a card down and count what it takes.",
	"The pipes stop. You keep counting the cards because you can no longer tell the room from the hand you are holding."
]
const SEAT_RETURNS := [
	"Two piles, the same count. You turn one over and find the nick you put in the ace. It belongs to your pack. You gather your cards. The glass clears enough to see the next chair.",
	"A white shoot has grown through the last trick. You lift the cards off it one at a time. Where your sleeve brushes the felt, a thousand tiny leaves turn towards you. You leave the pack there.",
	"The clerk leans towards you. ‘Now you’ll want the name of the person who sent me.’ You ask for your score instead. By the time you finish writing it down, the clerk has someone else’s face.",
	"The dealer asks you to cut. You show him the finished score. He turns it over and finds tonight’s opening hand in his own writing. At the next door you hear him ask again.",
	"All evening you wanted to go down to the water. With the last card face up, the wanting stops. Your hands are cold. They are holding six dry cards. You take them with you past the window.",
	"You call the last card by its name. A chair leg scrapes. For the first time since you sat down you can tell which side of the table you stood up from."
]
const EDITIONS := {
	"tide_daybreak":"Morning edition · Harbour steps dry at first light",
	"tide_drowned":"Morning edition · Lamps still burning beneath the quay"
}


static func book(game) -> Dictionary:
	return game.apartment().get_or_add("tide_clock", {"steps":[0,0,0], "fragments":[], "round":0, "egg":false, "fate":""})

static func note(game, key: String, heading: String, body: String) -> void:
	game.apartment().mail[key] = [heading, body]

const DEPUTIES := ["Martin Fuse","Flora Wren","Alma Veil"]
const DEPUTY_NOTES := [
	"Bring the time sheet to the Lock-In after closing. I have the copper hinge in the till. One deal, then we sign it over.",
	"The enamel shell is in the Salon piano bench. Come after the last dance. I’ll deal for the house.",
	"I hold the keys to the Keeper’s Stair tonight. Bring the hinge and shell. I’ll put the sapphire on the table myself."
]

static func keeper(game, index: int) -> String:
	var who: String = TRAILS[index][3]
	var id: String = game.backstories.ids[who]
	if (who == "Mara" and game.Ninth.mara_withholds_backing(game)) or not game.Company.present(game,id):
		return DEPUTIES[index]
	return who

static func trace_text(game,index: int) -> String:
	if index == 2 and book(game).has("widows_light"):
		var bearing := "%s copied the offshore bearing and the old name for the stair." % game.Town.host(game,"light")
		if book(game).steps[2] == 2:
			return bearing + " Win the Host’s public title at the House Without Address. To get an appointment you’ll still need the White circuit title, the copper hinge, the enamel shell and all nine champion inlays."
		return bearing + " The Host’s public title is already on record. " + trail_lead(game,2)
	if keeper(game,index)==DEPUTIES[index]:
		return ["The morning light shows a kitchen tally on the back of the sheet. Martin keeps the ledger at the Lock-In. Win the closing table and leave him the sheet.","On Circuit Wire the band plays the missing notes. Flora asks the next Salon winner to leave a forwarding address.","The watermark matches a Palace seal. Win the Palace title game. Alma keeps the key to the service stair. She needs to see the White circuit title, both earlier pieces and all nine champion inlays."][index]
	return TRAILS[index][7]

static func can_read_light_log(game) -> bool:
	if not game.Ninth.active(game) or not game.Town.host_present(game,"light") or game.Social.refuses(game,game.Town.host(game,"light")): return false
	var plot: Dictionary = game.Ninth.record(game)
	return not book(game).get("light_withdrawn",false) and plot.get("town",{}).has("light") and game.apartment().night > int(plot.get("widows_light_night",0)) and not book(game).has("widows_light")

static func read_light_log(game) -> bool:
	if not can_read_light_log(game): return false
	var record := book(game)
	record.widows_light = game.apartment().night
	if record.steps[2] < 3:
		var won_title := false
		for career: Dictionary in game.profile.colors.values():
			if career.get("ninth_seat",{}).get("public_titles",{}).has("host"): won_title = true
		record.steps[2] = 3 if won_title else 2
	if record.steps[2] < 4:
		note(game,"tide_trace_2",game.Town.host(game,"light")+" · The old bearing",trace_text(game,2))
	refresh(game)
	return true

static func observe(game, event: String) -> void:
	if not game.story_available() or game.state.get("practice", false):
		return
	var record := book(game)
	for i in TRAILS.size():
		var trail: Array = TRAILS[i]
		var stage: int = record.steps[i]
		if stage == 0 and event == trail[0]:
			record.steps[i] = 1
			note(game,"tide_lead_"+str(i),"A folded slip",trail[6])
		elif stage == 1 and event == trail[1]:
			record.steps[i] = 2
			note(game,"tide_trace_"+str(i),"A second impression",trace_text(game,i))
		elif stage == 2 and event == trail[2]:
			record.steps[i] = 3
	refresh(game)

static func missing_inlays(game) -> Array:
	var missing := []
	var fitted: Dictionary = book(game).get("inlays",{})
	for chapter in game.content.chapters:
		for venue in chapter.venues:
			if venue.has("champion") and not fitted.has(venue.id):
				missing.append(venue)
	return missing

static func pending_inlay_lead(game,room: Dictionary) -> String:
	if not game.QuestRewards.pending(game).has("inlay/"+str(room.id)): return ""
	return "Open Journal → Campaign → Review quest rewards and accept the %s to fit it to the egg’s rim." % room.champion.inlay

static func refresh(game) -> void:
	var record := book(game)
	for i in TRAILS.size():
		if record.steps[i] != 3: continue
		var host := keeper(game,i)
		var letter: String = DEPUTY_NOTES[i] if host==DEPUTIES[i] else TRAILS[i][8]
		if i == 2:
			if game.profile.colors.get("white",{}).get("cleared",0) < game.LEVELS or not missing_inlays(game).is_empty(): continue
			if not (record.fragments.has(TRAILS[0][5]) and record.fragments.has(TRAILS[1][5])): continue
			letter += " I counted all nine makers’ marks on the rim. Your seat at the Keeper’s Stair is reserved."
		record.steps[i] = 4
		note(game,"tide_invite_"+str(i),"Private game · "+host,letter)

static func trail_lead(game, index: int) -> String:
	var record := book(game)
	var trail: Array = TRAILS[index]
	match record.steps[index]:
		1: return trail[6]
		2: return trace_text(game,index)
		3:
			var needs := []
			for i in 2:
				if record.fragments.has(TRAILS[i][5]): continue
				if record.steps[i] == 0:
					needs.append(["win a game at the Boiler Room and keep the fitter’s time sheet","win a game at the Blue Note and check what the band wrote on your scorecard"][i])
				else:
					needs.append("follow the "+str(TRAILS[i][5])+" thread in your journal")
			if game.profile.colors.get("white",{}).get("cleared",0) < game.LEVELS: needs.append("win the White circuit’s final table")
			var missing := missing_inlays(game)
			if not missing.is_empty():
				var room: Dictionary = missing.front()
				needs.append("fit the remaining champion inlays (%d to find)" % missing.size())
				var collection := "%s has your address. To receive the invitation, %s." % [keeper(game,index)," and ".join(needs)]
				var pending := pending_inlay_lead(game,room)
				if not pending.is_empty(): return collection+" "+pending
				return collection+" Next maker: %s at %s." % [room.champion.name,room.name]
			if not needs.is_empty(): return "%s has your address. To receive the invitation, %s." % [keeper(game,index)," and ".join(needs)]
		4:
			var host := keeper(game,index)
			var site: String = game.venue_at((index+1)*4).id if index < 2 else "service_stair"
			var conflict: String = game.NightRoster.conflict(game,host,site)
			if not conflict.is_empty(): return conflict+" "+appointment_address(game,index)
			return "%s is expecting you. %s" % [host,appointment_address(game,index)]
		5: return "The %s is in your keeping." % trail[5]
	return ""

static func observatory_objective(game, at_fitting := false) -> String:
	var tide := book(game)
	var step: int = tide.get("vestments",0)
	var seat: int = tide.round
	if seat == game.Tide.FIELD.size():
		var promise: Array = game.Tide.PROMISES.get(tide.get("promise",""),[])
		var morning := "The Tide Observatory · Daybreak. All six seats are cleared."
		if not promise.is_empty(): morning += " " + str(promise[3])
		return morning
	elif seat < game.Tide.FIELD.size():
		var directions := "World Map → The Tide Observatory. Present the egg for the seat of %s." % game.Tide.FIELD[seat][0]
		if (at_fitting or seat >= 4) and step < 2:
			var garment: String = game.Wardrobe.CLOTHES[[34,33][step]][0]
			var evidence: String = ["the accession mark inside the hem","the needle holes against the harbour lights"][step]
			directions = "Keeper’s fitting · Wear the %s from the Wardrobe. Then go to World Map → The Keeper’s Stair and ask about %s." % [garment,evidence]
		elif seat >= 4 and game.apartment().outfit != 35:
			directions = "Wear the finished robes from the apartment Wardrobe. " + directions
		if tide.fate == "Drowned": directions = "The Tide Observatory · Drowned. The last seat is open for a rematch. " + directions
		return directions
	return ""

static func piece_use(game, inlay: bool, preview := false) -> String:
	var record := book(game)
	if record.egg: return observatory_objective(game)
	if inlay:
		var instruction := "Accept it to fit it to the egg’s rim." if preview else "Already fitted to the egg’s rim."
		return instruction + " Each champion’s inlay counts towards the invitation to the Keeper’s Stair."
	if preview and record.fragments.size() == 2:
		return "Accept the last piece to assemble the egg. Take it to the Tide Observatory on the World Map."
	return "Keep it with the other fragments. The three pieces fit together automatically when you collect the last one."

static func appointment_address(game, index: int) -> String:
	if index < 2: return "World Map → %s. Approach %s from the venue floor." % [game.venue_at((index+1)*4).name,game.Evenings.ENTRANCE]
	return "World Map → " + ("The Keeper’s Stair." if index == 2 else "The Tide Observatory.")

static func offers(game) -> Array:
	var record := book(game)
	var out := []
	for i in TRAILS.size():
		if record.steps[i] == 4:
			out.append(i)
	if record.egg:
		out.append(3)
	return out

const PROMISES = {
	"names":["Carry their names", "I’ll bring their names to the table.", "Under the drowned street names a list in your handwriting is still legible.", "At the morning roll call the porter reads each name you carried. People answer from the windows."],
	"record":["Leave the evidence here", "Keep the originals here. If I don’t come home, let the town read them.", "On a landing above the water somebody opens the packet you left at home.", "While the presses warm up, neighbours lay the original sheets out on the kitchen tables."],
	"quiet":["Keep the visit private", "No more names in other people’s books. Let me do this quietly.", "In an upstairs room a kettle whistles. Nobody calls a name through the dark.", "Breakfast is set for one more than usual. Nobody asks where you spent the night."]
}

static func public_ruling(game) -> String:
	if game.itinerary().get("story_revision",0) == game.Ninth.REVISION:
		return game.apartment().get("last_ninth_ending","")
	var current: String = game.inquiry().get("12","")
	if not current.is_empty(): return current
	var latest: String = game.apartment().get("last_settlement","")
	if not latest.is_empty(): return latest
	# Older saves did not record chronology. Only recall an unambiguous ruling.
	var legacy := ""
	for color in game.profile.colors:
		var ruling: String = game.profile.colors[color].get("flood_inquiry",{}).get("12","")
		if ruling.is_empty(): continue
		if legacy != "" and legacy != ruling: return ""
		legacy = ruling
	return legacy

static func doorstep(game) -> Array:
	var lines := []
	var guide: String = game.Company.guide(game)
	var choice := public_ruling(game)
	var farewells := {
		"publish":"The morning edition is wrapped round half the town’s suppers. Somebody has underlined a different name on every copy. Take a look before you go.",
		"sign":"The signature is dry. The floor at the quay is wet all the same. A woman asked me which part of the agreement keeps her shoes dry tomorrow.",
		"leave":"You walked out of the hearing. A porter waited by that door until morning in case you needed somebody to walk home with. He’s waiting downstairs again.",
		"witness":"Your petition got the scorer’s name entered under ‘witness’. Look how small the stool is in the photograph. Tonight you’ll have to pull it up for yourself."
	}
	lines.append("%s · %s" % [guide, farewells.get(choice,"A tram ticket lies beside the egg. Somebody paid for the return half as well. Nobody at this address wants the last word to be goodbye.")])
	# Prefer this circuit, then the player's other circuits. A past statement travels as a recorded trace.
	var colors: Array = [game.state.color]
	for color in game.profile.colors:
		if color != game.state.color:
			colors.append(color)
	for color in colors:
		var found := false
		for ending in ["exposed","backed","sealed"]:
			var files: Dictionary = game.profile.colors[color].get("circuit_file",{}).get("witness_statements",{})
			for id in files:
				if files[id].get("ending","") != ending or not game.statements.cases.has(id):
					continue
				var arc: Dictionary = game.statements.cases[id]
				var name: String = game.statements.witness_name(game,id)
				var message: String = arc.aftermath[ending]
				if LAST_WORDS.has(id):
					message += " " + str(LAST_WORDS[id][ending])
				lines.append("From the file · %s · %s\n%s" % [name,arc.title,message])
				found = true
				break
			if found:
				break
		if found:
			break
	var company: Dictionary = game.Company.book(game)
	for id in company.evenings:
		if game.Company.present(game,id):
			lines.append("%s · %s" % [game.social_actor(id), GOODBYES[id]])
			break
	if lines.size() == 1:
		lines.append("Inside the egg case · The fitter’s hinge, the enamel from the piano, the stone from the service stair. Three people could have kept their pieces. Your hand closes round the places where they joined.")
	return lines

const LAST_WORDS = {
	"milo":{"exposed":"Along the fold, in laundry blue, his sister has written: ‘If you want to know what a name costs, I charge by the dozen now.’","backed":"A bottle label inside bears two thumbprints and the words ‘Come through the loading door next time.’","sealed":"A fresh breakage ticket has been slipped inside. Nobody has signed for it."},
	"nell":{"exposed":"There is a pair of worn heel irons in the envelope. Nell has drawn the route home between them.","backed":"The driver has clipped you a return. The ink says ‘last bus’; the pencil says ‘we’ll wait’.","sealed":"The lost-property ticket is still good. Somebody has renewed it in pencil."},
	"mara":{"exposed":"A diner’s name has been cut from the clipping. In the gap you can see the hand holding the page.","backed":"A scrap of apron serves as a bookmark. There is flour in the crease.","sealed":"Six little grease spots have gone through the paper. The last one is smaller than the others."},
	"juno":{"exposed":"A sister’s letter, two words long, is pinned to the boot receipt: ‘They fit.’","backed":"Alf drew a kite above his name. The tail runs right off the edge of the page.","sealed":"An inland postmark has smudged into a grey thumbprint. There is still no letter inside."},
	"vera":{"exposed":"A milk-train stub falls out. Somebody has torn away the destination.","backed":"The edge of a room key has left its teeth in the page.","sealed":"There is a gap on the forwarding line wide enough for a person to disappear into."}
}

const GOODBYES = {
	"nell":"I put a bus penny in the paper fish. Don’t unfold him till you’re on your way back.",
	"kit":"There. The chair’ll hold. I’ll be cross if I’ve mended it for an empty flat.",
	"mara":"I wrapped the spoon in a cloth so it won’t knock against that egg. There’ll be soup when you get in.",
	"june":"Give me your hand. Remember where I let go in the waltz? That’s all this is. I’ll count you back in.",
	"ren":"I set tomorrow’s date before I came over. Took me three goes to get my hands steady. I’ve left room underneath it.",
	"agnes":"Listen. The pump’s running. Hold that sound in your head down there. Somebody up here is keeping watch."
}

static func promise(game, key: String) -> bool:
	if not game.story_available() or not book(game).egg or book(game).has("promise") or not PROMISES.has(key):
		return false
	var lines := doorstep(game)
	book(game).promise = key
	note(game,"tide_doorstep","The night before the Observatory","\n\n".join(lines) + "\n\nYou · " + PROMISES[key][1])
	return true

static func morning(game, drowned: bool, line: String) -> String:
	var key: String = book(game).get("promise","")
	var inlays: Dictionary = book(game).get("inlays", {})
	if not inlays.is_empty():
		line += " You feel the %s under your thumb on the rim of the egg." % str(inlays.values()[0]).to_lower()
	if PROMISES.has(key):
		line += " " + str(PROMISES[key][2 if drowned else 3])
	return line

static func enter(game, index: int) -> bool:
	if game.fatigued(): return false
	if not game.story_available() or game.state.has("victory_reward") or not offers(game).has(index):
		return false
	if index == 3 and book(game).round in [4,5] and (not game.Wardrobe.owned(game,35) or game.apartment().outfit != 35):
		return false
	var paused: Dictionary = game.state
	var level := (index + 1) * 4 if index < 3 else 12
	var host := ""
	if index < 3:
		host = keeper(game,index)
		var address: String = game.venue_at(level).id if index < 2 else "service_stair"
		if game.membership_due(address) > 0: return false
		if not game.NightRoster.conflict(game,host,address).is_empty(): return false
	if index == 3 and book(game).round == FIELD.size():
		book(game).round = 0
	game.state = {"color":paused.color, "level":level, "dealer":1,"sweep_scoring":true,
		"varied_route":paused.get("varied_route",false), "route_prefix":paused.get("route_prefix",0),
		"visitor_duel":{"tide":index,"round_index":book(game).round,"paused":paused,"stake":0}}
	if index<3: game.state.visitor_duel.keeper=host
	game.start_table()
	return true

static func reserve(game, index: int, commitment := "", local_entry := false) -> bool:
	if local_entry and (index not in [0,1] or game.venue().id != game.venue_at((index+1)*4).id): return false
	var paused: Dictionary = game.state
	var clock := book(game).duplicate(true)
	var home: Dictionary = game.apartment()
	var letter: Array = home.mail.get("tide_doorstep",[])
	if commitment != "" and not promise(game,commitment): return false
	if enter(game,index):
		game.state.visitor_duel.local_entry = local_entry
		if game.save() == OK: return true
	game.state = paused
	home.tide_clock = clock
	if letter.is_empty(): home.mail.erase("tide_doorstep")
	else: home.mail.tide_doorstep = letter
	game.capture_snapshot()
	return false

static func opponent(game,duel: Dictionary) -> Dictionary:
	var index: int = duel.tide
	var row: Array = FIELD[duel.round_index] if index == 3 else TRAILS[index]
	var name: String = row[0] if index == 3 else duel.get("keeper",keeper(game,index))
	var style: String = row[1] if index == 3 else row[4]
	var line: String = row[2] if index == 3 else DEPUTY_NOTES[index] if name==DEPUTIES[index] else row[8]
	if index == 3 and duel.paused.get("story_revision",0) == game.Ninth.REVISION:
		line = NINTH_SEEN[duel.round_index]
	return {"name":name,"trait":style,"personality":style.capitalize(),"dialogue":[line,line]}

static func settle(game) -> void:
	var duel: Dictionary = game.state.visitor_duel
	var record := book(game)
	if duel.tide == 3 and game.Ninth.Knowledge.active(game):
		var seat := str(FIELD[duel.round_index][0]).to_lower().replace("-","_")
		game.Ninth.Knowledge.receive(game,"tide/"+seat,"Your experience at the Tide Observatory","occult encounter","player","subjective")
		if duel.round_index >= 4:
			game.Ninth.Knowledge.receive(game,"tide/robed_seats","The keeper’s appointment","observed admission")
	var margin: int = game.state.players[0].points - game.state.players[1].points
	var minimum := 2 if duel.tide == 3 and duel.round_index >= 3 else 1
	game.state.result = "guest_win" if margin >= minimum else "guest_draw" if margin == 0 else "guest_loss"
	if margin < minimum:
		duel.outcome = "The appointment stands. You can try again at the same address."
		if minimum == 2: duel.outcome += " This seat requires a win by at least two points."
		if duel.tide == 3 and duel.round_index == 5:
			record.fate = "Drowned"
			record.get_or_add("outcomes", {})["Drowned"] = true
			note(game,"tide_drowned",EDITIONS.tide_drowned,morning(game,true,"The tide clock strikes thirteen and the streets go under. A second envelope, still dry, gives you yesterday’s date. The final deal can be played again."))
		return
	if duel.tide < 3:
		var piece: String = TRAILS[duel.tide][5]
		var host: String = duel.get("keeper",game.state.players[1].name)
		record.steps[duel.tide] = 5
		var title := piece
		var detail := "One of the three pieces of the harbour egg."
		if record.fragments.size() == 2:
			title += " and the assembled Fabergé egg"
			detail = "The last piece fits the egg together. Its mechanism points to the Tide Observatory."
		game.QuestRewards.offer(game,"fragment",str(duel.tide),title,detail,host)
		duel.outcome = host + " offers you the " + piece + "."
	else:
		record.round += 1
		var current_story: bool = duel.paused.get("story_revision",0) == game.Ninth.REVISION
		duel.outcome = SEAT_RETURNS[duel.round_index] if current_story else "One signature struck from the charter. The next seat waits."
		if record.round == FIELD.size():
			if game.Ninth.Knowledge.active(game):
				game.Ninth.Knowledge.receive(game,"tide/daybreak","Your sixth match","observed outcome","player","firsthand")
			if not game.unlocked("secret"):
				record.unclaimed_secret = true
				game.QuestRewards.offer(game,"deck","secret","Secret deck","Reveals rival hands and adds three Cassino points to each capture.","Tide Observatory")
			record.fate = "Daybreak"
			record.get_or_add("outcomes", {})["Daybreak"] = true
			var dawn := SEAT_RETURNS[5]+" Outside, the fish carts are coming down the quay. You have to step aside to let the first one through." if current_story else "The pipes fall silent. Day breaks over a harbour that belongs to the living."
			duel.outcome = morning(game,false,dawn)
			duel.outcome += "\n\nOn the dry harbour steps lies the Secret deck, still warm. At its tables every rival hand lies open to you, and each capture you make earns three extra Cassino points."
			note(game,"tide_daybreak",EDITIONS.tide_daybreak,duel.outcome)
	game.victory_reward("Tide clock · " + str(game.state.players[1].name))

static func receive_fragment(game,index: int) -> void:
	var record := book(game)
	var piece: String = TRAILS[index][5]
	if not piece in record.fragments:
		record.fragments.append(piece)
		if record.fragments.size() in [1,2]:
			var index_clothes: int = 32 + record.fragments.size()
			var garment: Array = game.Wardrobe.CLOTHES[index_clothes]
			game.QuestRewards.offer(game,"garment",str(index_clothes),garment[0],game.Wardrobe.USE[garment[3]],keeper(game,index))
	if record.fragments.size() == 3:
		record.egg = true
		var rim := "Nine makers’ marks turn together around the rim. " if missing_inlays(game).is_empty() else ""
		var directions := "The sapphire catches in the hinge. The Fabergé egg opens on a miniature of the harbour. Set it in the observatory lock."
		if game.Ninth.active(game):
			directions = "A collector commissioned this egg to reproduce the engraved plates. With the sapphire in place, the mechanism aligns the tide, the sky and the harbour landmarks. Follow the bearing to the Tide Observatory."
		note(game,"tide_egg","Admit one · The Tide Observatory",rim+directions+" For the fifth chair you must claim the keeper’s robes. Wear the archivist’s habit and go to the Keeper’s Stair on the World Map and ask about the hem.")
	refresh(game)
