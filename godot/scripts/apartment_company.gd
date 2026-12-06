extends RefCounted

# Each address supplies a different piece of the harbour's unofficial scorebook.
const ADDRESSES = {
	"cellar": ["Nell", "Put your thumb here while I tear it. The house keeps the white sheet. The blue one is ours. That little fish in the corner was how Len knew which end to put through the press.", "Keep the blue copy in your flat. If the house ever changes a result, I want somebody outside these four walls to have the other one."],
	"boiler": ["Kit", "Feel that dent in the clock case? When the furnace drowned, the fireman stopped the clock with his shovel. Seven minutes past. His time sheet has him shovelling till six.", "Copy the time off the dial. A man paid for a whole shift can still have been sent home in the middle of it."],
	"billiards": ["Rook", "We used to chalk the relief queue on that rail. You rubbed a name off when somebody got their supper. Look underneath. Someone wrote them all out before the cloth was changed.", "Get the names from the man who served the plates. The list upstairs counts meals; it doesn't tell us who ate."],
	"lock-in": ["Mara", "My father made that hatch low enough for children to reach. The morning after the flood they queued there with score tickets. We took every one. We had potatoes enough for three days.", "Ask who paid for day four. Give her time to answer. People who have had to feed a queue remember the faces in it."],
	"speakeasy": ["Ellis", "This door book cost me a week's tips. I numbered the leaves myself. Somebody has put a second Thursday between Wednesday and Friday, and the ink's the same brown I use.", "Take down the page numbers. In a hearing, a missing page is easier to explain than a whole extra day."],
	"jazz": ["Iona", "At the flood benefit the band had to stop while we counted the collection. You can hear the pennies on the test pressing. The printed programme calls that silence a minute for the dead.", "Find someone who was in the room. A pretty account in tomorrow's paper can outlive the people who could put it right."],
	"carriage": ["Vale", "Run your finger over Len’s staff ticket. A passenger punch ought to be round. This one has four corners, just like the luggage manifest. Somebody rode in the goods column.", "Write down the punch number before you give the ticket back. The conductor has his own book at the end of the line."],
	"salon": ["June", "I kept my tram fare in the hem of this dress all winter. I could have gone down to the station any night I liked. I kept finding reasons to play one more dance.", "When she tells you what she signed, listen for what time the train goes. There may only be time to do one thing."],
	"casino": ["Sable", "There are two delivery boys at my grille. One takes the blue slips to the people who won. The other takes the white ones to houses that never bought a ticket.", "Ask for the second boy's round. We've been following the winners all this time. Let's see who else gets a knock."],
	"penthouse": ["Celeste", "That dry strip across the street is the width of my dining table. I had the table moved yesterday. Down there they've moved the sandbags the same eighteen inches.", "Mark the old line and the new one. The people downstairs ought to know who's been choosing where their water goes."],
	"vault": ["Quinn", "Hold the page sideways. You can shave the word off vellum; you can't shave the dent out of the leaf beneath. Somebody leaned hard on the first letter.", "Put the two copies edge to edge. Before you let anyone name a debtor, make them read what the tenth person signed as."],
	"host": ["The Host", "They've set a glass of water at every chair but yours. The last man asked for a pencil instead. I still have it here. Would you like me to sharpen it?", "Bring the blue sheets in with you. When they read the agreement, you'll have the names of the people who weren't invited to hear it."]
}

static var nights: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/night_circuit.json"))

const DECK_PAGES = {
  "red": [
    "There is a penny in the spine of the tab book. The potman says the first person who ran short put it there to start a fund.",
    "A woman came for that penny. She put down two when her shift ended. By closing nobody could agree which penny was the first.",
    "The potman has stopped counting names. He counts breakfasts. He asked for a blank page to start tomorrow’s column."
  ],
  "orange": [
    "A carter has chalked three little boxes on his sleeve. One is the freight. One is his pay. I asked about the third. He buttoned his coat.",
    "The third box was for the boy who walks ahead of a loaded cart. The contractor had entered them both as one man.",
    "The boy came to the flat with a receipt in his own name. The carter’s copy still has the little boxes. He let us trace them."
  ],
  "yellow": [
    "After closing the cleaner sweeps the buttons into one hand and the counters into the other. Once a week somebody turns up short of both.",
    "A green button from the floor went back on the cloakroom girl’s coat. She recognised the thread before she saw the colour.",
    "The cleaner has a little drawer for lost things. A Palace clerk tried to inventory it. She made him describe what he had lost first."
  ],
  "green": [
    "The boy who calls time on the quay sings the last number flat. His father used to call the shifts that way. You can hear it down the street.",
    "We heard the same flat note on the other bank. It was his sister, giving the late shift a minute to catch the ferry.",
    "The foreman brought a metronome. The two callers kept their minute anyway. The ferry got away with every hand aboard."
  ],
  "blue": [
    "The carpenter signs his work under the joint, where no steward ever looks. He showed us the underside of a stool before he set it down.",
    "At the club we found that same signature beneath a lectern. The contractor’s bill said imported. We sent the carpenter a rubbing.",
    "The old man came in his good coat to see the rubbing. He put a second name beside his. His apprentice had cut the joint."
  ],
  "indigo": [
    "The woman mending the costumes plays the queen in the matinee. At night she shortens the king’s sleeves for somebody taller.",
    "A company photograph has the two actors in one another’s coats. On the back the dresser has written their wages. They differ by half.",
    "After the show the dresser called the bow herself. The taller actor waited while she took the first step onto the stage."
  ],
  "violet": [
    "A girl at the tram stop asked me to change a penny for two ha’pennies. One buys her ride. One buys her brother’s place in the queue.",
    "There are ha’pennies tied inside the hems of the club coats. Fare home, the girls say. The cloakroom porter never disturbs a stitch.",
    "Somebody left a saucer of small change by the last tram. No sign. Everybody on the platform seemed to know what it was for."
  ],
  "black": [
    "The silver spoons have the club stamp on the bowl. Under the handle is a much older stamp. A cook showed me where to put my thumb.",
    "The stamp under the handle belongs to the relief kitchen. The cook remembers buying twelve spoons by weight and bringing them home in her apron.",
    "One spoon went back downstairs in a folded napkin. Nobody called it a theft. The kitchen girl served the first bowl with it."
  ],
  "white": [
    "Four laundry marks on one napkin. Four women washed it before it was fine enough for this room. The house mark went on last.",
    "We took the napkin from door to door. Each woman knew the next address without reading the mark.",
    "The four washers came for tea. On the back of the receipt they signed in the order in which the linen passes through their hands."
  ],
  "secret": [
    "Under the baize a loose thread beats against my knuckle. Upstairs somebody is working a treadle. Stop listening when the needle stops.",
    "The seamstress has gone for supper. In the empty room the flywheel still turns. She asked us to write down exactly when it comes to rest.",
    "A woman came upstairs to stop the wheel herself. There is oil on the page where she steadied my hand. Her fingers were quite warm."
  ]
}

static func earlier_copy(game, site: String) -> bool:
	if site in game.circuit_file().get("previous_addresses", []):
		return true
	for color in game.profile.colors:
		if color == game.state.color:
			continue
		var wallet: Dictionary = game.profile.colors[color]
		var archive: Dictionary = wallet.get("circuit_file", {})
		if site in archive.get("guided_addresses", []) or wallet.get("table_records", {}).get(site, {}).get("cleared", false):
			return true
	return false

# Quiet company, something to do together, a note while away, a personal gift and its use as a clue.
const FRIENDS = {
	"nell":["I brought chips wrapped in yesterday's results. Pick the vinegar end. The type's run on that side anyway.", "Fold paper fish", "She shows you the fold Len taught her. Your fish leans to the left. Nell puts it on the mantel where it can keep an eye on the scores.", "Missed you by half a minute. Your neighbour took in the washing before the shower. You might take her the late edition.", "A folded paper fish", "The tail points left, like Len’s mark on the dock tally. Nell made this one from a bus timetable."],
	"kit":["Your chair's been talking to me ever since I sat down. Listen when I lean to the right. That's a loose joint, not a split.", "Mend the chair", "You hold the chair while Kit drives a wedge. Afterwards you both sit very still, waiting for the old squeak. It never comes.", "I oiled the hinge. If you hear a knock tonight, it'll be somebody at the door for once.", "A brass folding rule", "One edge is black with furnace soot. Kit has nicked the height of the old boiler-house waterline into the brass."],
	"mara":["I put a spoon in each of my coat pockets. It was either that or make you come downstairs and wash up.", "Share supper", "She lets you peel the onions and corrects your grip only once. By the time the pot is empty you've heard the first names of half the kitchen.", "There's a bowl upside down over your supper. Set it on the hob before you take your coat off.", "An enamel supper token", "Six shallow nicks around its rim count the extra suppers Mara's kitchen served on flood night."],
	"june":["Push the rug back a foot. The wireless runs a little slow, but I can dance to anything that keeps its own bad time.", "Learn the benefit waltz", "June counts you in by tapping the back of your hand. On the third turn she lets go. You get all the way round before either of you laughs.", "The floor at your landing has better spring than the Salon. I tried it while I waited. Apologise to the people underneath.", "A pencilled dance card", "Between the benefit waltzes June pencilled in the last departure from the station."],
	"ren":["Mind my cuff. I set the band’s handbills after the last set. Once they printed my name over my sister’s tune. Now I stay until I’ve seen the proof.", "Set a line of type", "Ren lets you set your street name backwards in her composing stick. You take a proof on the tea bill and pin it up the right way round.", "The paper boy has a key to the street door. If an edition goes missing, come to the composing room. We keep the first pull.", "A compositor’s proof", "The first impression still shows the address a later edition struck from the relief notice."],
	"agnes":["I've got a puzzle for you. Two washers, same size. One spent a winter turning and the other spent it in somebody's invoice drawer. Close your eyes.", "Sort the pump fittings", "You pick the worn washer by touch. Agnes tips the rest onto the saucer and asks you to teach her the trick you just learned.", "Saw a new coat of paint on the pump. The engineer's figures are on the stone behind it. Paint can't reach there.", "A rubbing of the impeller", "A worn tooth interrupts the ring. Agnes can identify the pump from that gap alone."]
}

const CALLING_CARDS = {
	"nell":"Keep yesterday’s scores. I can do something with the wrapper once you’ve read them. Send word if you’re in tonight. — Nell",
	"kit":"Next time I pass your landing I’ll bring my tools. I heard that chair of yours from the stairs. Let me know when you’re home. — Kit",
	"mara":"How many bowls have you got? Two will do. Send word and I’ll bring supper after we close. — Mara",
	"june":"I’ve a night off and your downstairs neighbour already knows the tune. Let me know if you’re home. — June",
	"ren":"I set our handbills at the print room and they let me keep the first pull. Send word and I’ll bring it round after the last set. — Ren",
	"agnes":"I found something in the pump drawer you could tell by touch. Invite me over and I’ll bring it in my pocket. — Agnes"
}

static func visiting_status(game, id: String) -> String:
	var who: String = game.social_actor(id)
	if game.Household.distant(game,who): return who+" has asked to keep your meetings professional."
	if id == "mara" and game.Ninth.mara_withholds_backing(game): return "Mara has stopped private visits. You can still eat at the Blind Door."
	if game.Asylum.partner(game) and game.Asylum.barred_persona(game,id): return who+" can meet you in town. The Asylum porter will not let them upstairs."
	if present(game,id): return ""
	if id == game.persona_id(): return "This card is filed under your own name."
	if game.circuit_file().get("relief_shift","") == id and game.inquiry().get("12") != "witness":
		return game.relief_account()
	match game.circuit_file().people.get(who,{}).get("status","alive"):
		"dead": return "%s’s card is kept here in remembrance." % who
		"missing": return "No forwarding address for %s." % who
	if id == "mara" and game.circuit_file().get("kitchen_promise") == "broken":
		return "Since the kitchen names were read out, Mara has stopped coming to supper."
	if game.disliked(who,id): return "%s is keeping their distance for now." % who
	return "%s is no longer taking social calls." % who

# Details learned at home acquire a second meaning at a particular address.
const RECOGNITIONS = {
	"billiards":["kit","Run your thumb underneath that rail the way Kit showed you with the chair. The old lettering is in the wood. The new names are only in the varnish."],
	"carriage":["nell","Fold the corner along Len's little fish, like the one on your mantel. The two halves of the ticket meet at the staff punch. He went through that gate."],
	"lock-in":["agnes","Look at the mark beside the pump allowance. That's the worn tooth Agnes showed you. The kitchen was paying for the boiler-house pump as well as its own."],
	"casino":["mara","The girl waiting at the second grille has a spoon in each pocket. You've eaten with Mara. That's how her lot carry a meal upstairs when both hands are full. Ask the girl who eats up there."],
	"penthouse":["june","The music from downstairs has reached the third turn. June taught you where to let go. That's when the patrons stop watching the service door and the delivery boy slips through."],
	"vault":["ren","Read that street name backwards, the way Ren taught you. A loose line of type fell against the wet sheet. The address was in the original before somebody lifted it out."]
}

const RETURN_VISITS = {
	"nell":["Your paper fish is still up there. Got a copper for the last bus? I walked home last time.","Put by the bus fare"],
	"kit":["I listened on the stairs. That chair hasn’t squeaked since Tuesday. Let’s see how she sits.","Try the mended chair"],
	"mara":["I peeled the onions at work. Last time you did the lot and ate your supper cold.","Set out the bowls"],
	"june":["Do you remember the turn? Let’s see if you can count us in over that wireless.","Lead the waltz"],
	"ren":["Feel how thick that envelope is. I ran the press on for a minute after you set your street name.","Open the printer’s envelope"],
	"agnes":["Here’s your saucer again. Tell those washers apart and I’ll show you what else I brought.","Try the washers again"]
}

const NEXT_EVENING = {
	"nell":"The fish is still on your mantel. Nell puts a penny beneath its nose. ‘Bus fare,’ she says, and gets up to put the kettle on.",
	"kit":"Kit tries the chair you mended together. It holds. He takes the pencil from behind his ear, considers the job finished and asks how your game went.",
	"mara":"This time Mara brings the onions already peeled. ‘Your turn to tell a story,’ she says, putting the pot between you.",
	"june":"June waits until you count the band in yourself. Halfway round she changes direction. This time you follow her without looking at your feet.",
	"ren":"Ren brings the address you set, printed on a little stack of luggage labels. ‘Everyone ought to get their name in print for a decent reason once.’",
	"agnes":"Agnes gives you the two washers again. You get them right without closing your eyes. She empties a pocketful of dominoes onto the table instead."
}

static func guide(game) -> String:
	var actor := guide_actor(game)
	return "The night ledger" if actor.is_empty() else game.social_actor(actor)

static func guide_actor(game) -> String:
	for actor in ["osric","nell","kit"]:
		if game.circuit_file().get("relief_shift","") == actor and game.inquiry().get("12") != "witness": continue
		var who: String = game.social_actor(actor)
		if game.Asylum.partner(game) and game.Asylum.barred_persona(game,actor): continue
		if actor != game.persona_id() and game.circuit_file().people.get(who,{}).get("status","alive") == "alive":
			return actor
	return ""

static func book(game) -> Dictionary:
	return game.apartment().get_or_add("company", {"friends":{}, "gifts":{}, "visits":{}, "guest":"", "evenings":{}})

static func present(game, id: String) -> bool:
	if game.Household.distant(game,game.social_actor(id)): return false
	if game.circuit_file().get("relief_shift","") == id and game.inquiry().get("12") != "witness": return false
	if id == "mara" and game.circuit_file().get("kitchen_promise") == "broken": return false
	var who: String = game.social_actor(id)
	if game.disliked(who,id): return false
	var person: Dictionary = game.circuit_file().people.get(who,{})
	return id != game.persona_id() and person.get("status","alive") == "alive" and person.get("suspicion",0) <= person.get("trust",0) + 1 and game.statements.record(game,id).get("ending","") != "exposed"

static func supper_visit(game,id: String,topic: String) -> String:
	if id not in ["mara","nell"] or not game.Asylum.turned(game): return ""
	var company := book(game)
	if not company.friends.has(id) or company.guest!=id or not can_visit_home(game,id): return ""
	var visits: Dictionary = company.get_or_add("supper_visits",{})
	var night: int = game.apartment().night
	if not visits.has(id):
		if topic!="stay": return ""
		visits[id]=night
		return "Mara fits your full bowl inside her empty one and covers both with a cloth. ‘I know what I put in it. You needn’t pretend for my sake.’" if id=="mara" else "Nell wraps your untouched chips back up. ‘I used to do that for Len when he couldn’t eat. Fold it tight or the vinegar gets through.’"
	if topic=="stay":
		return "Mara sits with the empty bowl between her hands. ‘Deal us a hand while the kettle boils.’" if id=="mara" else "Nell flattens the chip paper and reads you the scores from the clean side."
	if int(visits[id])==night or topic!="": return ""
	return "Mara brings one bowl. She gives you the loaf to slice for her. ‘Keep me company while I eat? I’ve got a bet on the late result.’" if id=="mara" else "Nell has brought a single portion. She puts the wrapped parcel between you and gives you the sports page to read to her."

static func can_visit_home(game,id: String) -> bool:
	if id == "mara" and game.Ninth.mara_withholds_backing(game): return false
	return present(game,id) and not (game.Asylum.partner(game) and game.Asylum.barred_persona(game,id))

static func refresh(game) -> void:
	var company := book(game)
	var wallet: Dictionary = game.progress(game.state.color)
	for id in FRIENDS:
		if id == "mara" and game.Ninth.mara_withholds_backing(game): continue
		if not present(game,id) or company.friends.has(id):
			continue
		var who: String = game.social_actor(id)
		var person: Dictionary = game.circuit_file().people.get(who,{})
		var warmth := maxi(wallet.rivals.get(who,{}).get("affinity",0),wallet.visitors.bonds.get(id,{}).get("regard",0))
		if game.relationship_value(who) >= 7 or maxi(warmth,person.get("trust",0)-person.get("suspicion",0)) >= 2:
			company.friends[id] = true
			game.apartment().mail["calling_card_"+id] = [who+" · My visiting card", CALLING_CARDS[id]]
	if company.guest != "" and not can_visit_home(game,company.guest):
		company.guest = ""

static func file_door_promises(game) -> void:
	if game.uses_venue_memberships(): return
	var company := book(game)
	var promises: Dictionary = company.get_or_add("door_promises",{})
	for level in range(1,game.LEVELS+1):
		if game.ticket(level).is_empty(): continue
		var room: Dictionary = game.venue_at(level)
		var id: String = game.DOOR_SPONSORS.get(room.id,"")
		if not company.friends.has(id) or promises.has(room.id) or game.admission_book().has(room.id) or not game.sponsor_available(id): continue
		promises[room.id] = room.name
		game.apartment().mail["guest_list_"+room.id] = [game.social_actor(id)+" · "+room.name,game.GUEST_LIST_LINES[room.id][0]]

static func away(game, rng := RandomNumberGenerator.new()) -> void:
	refresh(game)
	var company := book(game)
	var key := "%s/%s" % [game.state.color, game.venue().id]
	var night: int = game.apartment().night
	if company.visits.get(key,-1) == night:
		return
	company.visits[key] = night
	company.guest = ""
	var friends: Array = company.friends.keys().filter(func(id): return can_visit_home(game,id) and game.social_actor(id)!=game.Household.resident(game))
	if friends.is_empty():
		return
	# These draws belong to the social evening, separately from cards and loot.
	var friend: String = friends[rng.randi_range(0,friends.size()-1)]
	var event := rng.randi_range(0,3)
	if event == 0:
		return
	var row: Array = FRIENDS[friend]
	var who: String = game.social_actor(friend)
	if event == 1 and game.NightRoster.can_invite_home(game,who):
		company.guest = friend
	elif event in [1,2] or company.gifts.has(friend):
		var heading := "social_note_"+friend
		game.apartment().mail[heading] = [who+" · Called while you were out", row[3]]
		game.apartment().read.erase(heading)
	else:
		company.gifts[friend] = true
		game.apartment().mail["social_gift_"+friend] = [who+" · A parcel by your door", "%s\n%s" % [row[4],row[5]]]

# Each comparison requires the player to have opened both signed night copies.
const COMPARISONS = {
	"billiards/cellar": ["Six names on two counts","The wrapper and the rail each carry six initials in the same order.","The same children appear in both accounts.","Each set of initials belongs to a different supper.","The initials match all the way down, including the one crossed out. The relief office may have counted one group twice."],
	"boiler/cellar": ["Put the evening in order","The fitter’s sheet gives the end of his shift. The Cellar wrapper carries the cook’s later tally.","The shift ended before the chips were counted.","The fitter was still on shift when the cook made her tally.","The cook’s hour comes after the fitter signed out. That tells you which people could have been at both places."],
	"billiards/boiler": ["The short strokes","A short mark appears beside the supper portions and beside the hours on a fitter’s sheet.","Compare the quantities before treating the marks alike.","Both marks must record half an hour.","On the rail the short mark sits between a plate and a half plate. A clerk could mistake it for the mark on the time sheet."],
	"jazz/speakeasy": ["The two Thursdays","The doorman’s sheet and the programme both carry an extra Thursday for the same benefit.","Check whether two offices entered the same night.","A second benefit must have taken place.","The start time and the name of the band agree. Both houses appear to have charged for the same night."],
	"carriage/jazz": ["The whistle on the pressing","The recording ends on the whistle. The departure slip gives the hour of the night mail.","Use the departure slip to establish a possible time.","The pressing proves who took the money.","The whistle helps place the counting. It can’t identify who carried the collection away."],
	"carriage/speakeasy": ["A punch through two dates","The door sheet bears the same punch on both Thursdays. There’s a matching impression on the night mail stub.","Keep open the possibility that a second copy went by train.","The punch proves the conductor made the false entry.","The train could have carried the duplicate. A mark on a stub doesn’t tell you who wrote the date."],
	"casino/penthouse": ["The sandbag route","The delivery list bends around the dry houses in the sandbag sketch.","Compare which streets the second boy could reach.","The two rounds must have followed the same route.","On the second round the boy had to go round the protected plots. Compare the addresses before trusting the combined receipt."],
	"casino/vault": ["Witness and payee","The dent under the scraped name fits the counterfoil for the second delivery. The receipt shows a separate payee.","The person who witnessed the receipt needn’t have collected the money.","Every name pressed into the receipt belongs to a payee.","There are two places to sign. The damaged name fits the witness line."],
	"penthouse/vault": ["The plot beyond the bags","The survey shows ten plots. From the service window you can place nine inside the sandbags.","Compare the witness’s plot with the unprotected street.","All ten plots received the same protection.","The agreement marks the tenth plot as witness. It’s the one outside the line of sandbags."]
}

static func available_comparisons(game) -> Array[String]:
	var heard := PackedStringArray()
	var file: Dictionary = game.circuit_file()
	for level in file.get("copy_read",{}):
		if not file.get("night_copy",{}).has(level): continue
		heard.append(game.venue_at(int(level)).id)
	var available: Array[String] = []
	for key in COMPARISONS:
		if key.get_slice("/",0) in heard and key.get_slice("/",1) in heard:
			available.append(key)
	return available

static func compare_copies(game, key: String, supported: bool) -> bool:
	if not game.story_available() or key not in available_comparisons(game): return false
	var notes: Dictionary = game.circuit_file().get_or_add("copy_comparisons",{})
	if notes.has(key) and (notes[key] or not supported): return false
	var reconsidering := notes.has(key)
	notes[key] = supported
	if game.save() == OK: return true
	if reconsidering: notes[key] = false
	else: notes.erase(key)
	game.capture_snapshot()
	return false

static func stage_note(game, level: int) -> String:
	var site: String = game.venue_at(level).id
	var page: Dictionary = nights[site]
	var note: String = page.return_home if earlier_copy(game,site) else page.home
	if level in [1,5,9]:
		note += " " + str(DECK_PAGES[game.state.color][floori(level / 4.0)])
	var attempts: int = game.circuit_file().get("setbacks", {}).get(site, 0)
	if attempts >= 2:
		note += " I put the losing slips behind the winning one. The people who kept your seat deserve a place in the book too."
	var choices: Dictionary = game.inquiry()
	if level == 4 and choices.has("4"):
		note += " Nell has written the address on her copy." if choices["4"] == "letter" else " I left the address off Nell's copy, as you promised Mara."
	if level == 8 and choices.has("8"):
		note += " Len can put his own words on it now." if choices["8"] == "station" else " I'll take down what you read aloud. Len's last shift belongs in the record too."
	if level == 12 and choices.has("12"):
		note += " " + str(game.Narrative.DECISIONS[12][choices["12"]][1])
	return note

static func file_stage(game) -> void:
	if game.revisit_level != 0 or game.state.result not in ["cleared","won"]:
		return
	var pages: Dictionary = game.circuit_file().get_or_add("night_copy",{})
	var key := str(game.state.level)
	if not pages.has(key):
		pages[key] = stage_note(game,game.state.level)

static func arrival(game) -> Array:
	if game.revisit_level != 0 or game.venue().id in game.circuit_file().get("guided_addresses",[]):
		return []
	var beat: Array = ADDRESSES[game.venue().id]
	var local: String = beat[0]
	var lines := []
	var familiar := earlier_copy(game,game.venue().id)
	if local != game.social_actor(game.persona_id()) and game.at_night_post(local,game.venue().id):
		var local_line: String = nights[game.venue().id].return_local if familiar else beat[1]
		lines.append({"speaker":local,"text":local_line})
		if game.venue().id == "salon":
			var recollection: String = game.NightMail.salon_recollection(game)
			if not recollection.is_empty(): lines.append({"speaker":local,"text":recollection})
	var chaperone := guide(game)
	var speech: String = nights[game.venue().id].return_line if familiar else beat[2]
	var decisions: Dictionary = game.inquiry()
	if game.state.level == 1 and familiar:
		speech = "A fresh page for the %s deck. %s " % [game.color(game.state.color).name, game.Variety.ARCS[game.state.color][0]] + speech
	elif game.state.level == 1:
		if game.venue().id != "cellar":
			speech = "The house keeps the white sheet. Take this blue duplicate for our night copy. " + speech
		speech = ("Bell showed me how to keep the night copy when Len first went missing. " if chaperone == "Nell" else "I used to carry the scorer's book from pub to pub on the last tram. ") + "I'll walk the circuit with you. I'll leave notes at the flat after closing, and call when there's something we ought to talk through. " + speech
	elif game.state.level == 5 and decisions.has("4"):
		if decisions["4"] == "letter":
			speech += " The letter’s in the post. Start with the night-mail round."
		else:
			speech += " That address was given in confidence. Ask for the round, and keep the name off the counter."
	elif game.state.level == 9 and decisions.has("8"):
		speech += " Len is home. Ask for the wage book before anyone has time to bring his account up to date." if decisions["8"] == "station" else " The cashier still has Len’s last wages. He wants a receipt signed by the man whose death they entered on the wage slip."
	var in_person: bool = chaperone != "The night ledger" and game.at_night_post(chaperone,game.venue().id)
	var attribution := "In the guide’s notebook: " if chaperone == "The night ledger" else "A note from %s: " % chaperone
	lines.append({"speaker":chaperone if in_person else "", "text":speech if in_person else attribution+"“"+speech+"”"})
	var recollection: Array = RECOGNITIONS.get(game.venue().id,[])
	if not recollection.is_empty() and book(game).evenings.has(recollection[0]):
		lines.append({"speaker":chaperone if in_person else "", "text":recollection[1] if in_person else attribution+"“"+str(recollection[1])+"”"})
	return lines

static func setback(game) -> void:
	if game.revisit_level or game.state.get("practice", false):
		return
	var site: String = game.venue().id
	var counts: Dictionary = game.circuit_file().get_or_add("setbacks", {})
	counts[site] = int(counts.get(site, 0)) + 1

static func retry_line(game) -> Dictionary:
	var site: String = game.venue().id
	var count: int = game.circuit_file().get("setbacks", {}).get(site, 0)
	var beat := [1, 2, 5].find(count)
	if game.revisit_level or beat < 0:
		return {}
	var text: String = nights[site].loss[beat]
	if beat == 1:
		for rival in game.state.players.slice(1):
			var person: Dictionary = game.circuit_file().people.get(rival.name,{})
			if person.get("status","alive") != "alive":
				continue
			if person.get("suspicion",0) > person.get("trust",0):
				text += " %s nudges your chair out with one shoe. There is still room at the table, even now." % rival.name
				break
			if person.get("trust",0) >= 2:
				text += " %s turns your glass upside down to keep your place." % rival.name
				break
	return {"speaker":"The night ledger","text":text,"memory":"loss/%s/%d" % [site,count]}
