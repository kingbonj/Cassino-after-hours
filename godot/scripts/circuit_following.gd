extends RefCounted

const Supporters = preload("res://scripts/circuit_supporters.gd")

# [clears, venue, address, introduction, invitation, reply, later recollection]
const REGULARS := {
	"Hettie Pike": [1,"cellar","Copper Cellar","I chalk the scores above the laundry copper. The girls made me rub out your name twice. Will you spell it for us?","Write it in her scorebook.","Lovely. Elsie had you down as a racehorse. She owes me sixpence.","The girls put a saucer over your name when the steam comes up. Only name on the board that gets one."],
	"Dev Malik": [2,"billiards","Green Rail","I punch tram tickets. After the late fixture I ask the upstairs passengers to reconstruct the deal. Half the car reckons you'd have held the two of spades. Would you?","Sit down and lay out the cards.","Ah! We counted the one under the build twice. Wait till I tell the top deck.","A woman rode past her stop last night arguing your build. Came back on my tram still arguing."],
	"Mabel Reed": [4,"speakeasy","Paper Lantern","Yours was the first name on the fixture boards people asked me to make bigger. Fancy helping me paint tomorrow's board? Just us, before the queue comes.","I'd like that. Save me a brush.","Wear something you can bear to spoil. I'll send the hour round.","Somebody touched your name before the paint dried. I've left their thumbprint there."],
	"Julian Bellis": [7,"salon","Velvet Salon","I screened your last deal in chalk slides when the reel broke. They hissed when I got the film running again. Come see the slides with me?","I'd like a seat beside the projector.","I'll keep the good stool free. Mind the splice tin on the stairs.","The lad who paints our slides has worn his white pencil to a nub doing your cuffs."]
}

const DATES := {
	"Mabel Reed": ["Tea behind the fixture board","Meet me at the Paper Lantern bar after the lettering shift. There's tea in the flask and exactly one clean cup.","The board's dry. I kept this little offcut with our initials. Shall I put it by my bed or would that make things awkward?","She pockets the offcut and kisses the blue paint on your knuckle.","She paints a tiny saucer under the initials. ‘Tea club, then. Same time next week.’","That scrap's still on my bedside table. One of these days I'll get the blue off you.","I've bought a second cup for our tea club. Don't let the scorers borrow it."],
	"Julian Bellis": ["The second stool","Meet me at the Velvet Salon bar when the last reel's in. I've brought the glass slide I couldn't show a whole house.","He holds the slide to the lamp. It's you laughing between hands. ‘I kept hoping you'd look up at the booth. Was I imagining things?’","He folds your hand round the slide. For once he lets the silence run.","‘Friends it is.’ He shows you the next slide. It's the scorer fast asleep.","I leave the booth lamp on now so you can see me wave.","Come up to the booth whenever you like. Your stool's got your name underneath."]
}

const KEEPSAKES := {
	"Mabel Reed": ["A strip of painted wood","I made the board big enough for both our names. Mine's on the back where the punters can't get at it. Come by after the crowd goes, love. — M.","Kept the offcut for our tea club. Painted a tiny ring where your cup stood. Tea did a better job of the colour than I did. — M."],
	"Julian Bellis": ["A strip of film leader","Count the little white crosses. One for every time you looked up at the booth. Any more and I'll have to buy another reel. Yours, J.","Found a frame of the scorer waking up. Enclosed for your private collection, with the compliments of the man in the booth. — J."]
}

const CODES := {
	"linen_fold":[2,"Laundry chit · No sum owing","Three cuffs. Two collars. The seventh fold belongs to the house. Someone has pierced the paper where the price ought to be."],
	"empty_glass":[5,"A coaster sent without postage","A glass drawn rim down. Underneath, in a careful hand: When the room drinks, leave one mouth shut."],
	"short_bell":[7,"A timetable with no station names","The printed seven has no foot. Someone has drawn it back in with a violet pen. The short bell travels empty. The long bell carries a name. There is no address, but the envelope fits through your door."]
}
const FAVORS := {
	"spare_chair":[7,"The empty chair","The same pinhole sits where a stamp should be. This time the writing is plain. We would like a public result that looks quite ordinary. Return to the Copper Cellar for a replay. Finish below first place. The other chairs need know nothing.","Replay the Copper Cellar and finish below first place.","The Cellar result has been entered in a second hand. No names appear beside it."],
	"grey_umbrella":[8,"Lost property","A glass is stamped rim down on the flap. At the Blue Note bar ask who claims the grey umbrella. Come in person. We judge a promise by who turns up to keep it.","Ask the Blue Note bartender who claims the grey umbrella.","Your caller left with the umbrella. Next morning a grey thread was tied round your door latch."],
	"last_collection":[10,"A question of time","The short bell travels empty. Find out when the Night Mail's sealed score returns leave the bar. Send us the hour. The conductor has good reason to keep it private.","Ask at the Night Mail bar about the sealed score returns. Send the hour from this letter if you choose.","The collection time went out in your hand. The carbon came back with your name underlined."]
}

static func enabled(game) -> bool:
	return game.story_available() and not game.state.get("practice",false)

static func book(game) -> Dictionary:
	return game.apartment().get_or_add("following",{"rank":0,"people":{},"favors":{}})

static func request_slot(game) -> bool:
	var home: Dictionary = game.apartment()
	var night: int = home.night
	var record := book(game)
	if record.get("request_night",-1) == night or home.get("lantern_raid_night",-1) == night: return false
	record.request_night = night
	return true

static func sync(game) -> bool:
	if not enabled(game): return false
	var h: Dictionary = game.apartment()
	var b := book(game)
	var rank := maxi(b.rank,game.tailor_progress())
	var changed: bool = Supporters.sync(game) or rank != b.rank
	b.rank = rank
	var stamp := "%d/%d" % [rank,h.night]
	for who in DATES:
		if game.Household.distant(game,who): continue
		var p: Dictionary = b.people.get(who,{})
		var can_meet: bool = game.Relationships.may_court(game,who)
		if who == "Mabel Reed" and game.Ninth.active(game):
			can_meet = game.relationship_value(who) == 10 and game.Household.weekly_familiar(game,who)
		if can_meet and p.get("bond") == "invited" and int(h.night) > int(p.night) and not h.mail.has("date_"+who):
			h.mail["date_"+who] = [who+" · "+DATES[who][0],DATES[who][1]]
			changed = true
		var bond: String = phase(game,who)
		if who == "Mabel Reed" and mabel_parted(game): continue
		if bond in ["romance","friend"] and rank >= 9 and h.night > int(p.get("met",h.night)) and not h.mail.has("keepsake_"+who):
			h.mail["keepsake_"+who] = [who+" · "+KEEPSAKES[who][0],KEEPSAKES[who][1 if bond == "romance" else 2]]
			changed = true
	if b.get("social_stamp") != stamp:
		for who in REGULARS:
			var r: Array = REGULARS[who]
			if rank >= r[0] and not h.mail.has("stand_"+who) and not h.get("waiting_post",{}).has("stand_"+who):
				game.EveningPost.send(game,"stand_"+who,[who+" · From the rail","For %s. %s asked after you by name. You'll find them at the %s bar next time you play there. — The circuit desk" % [game.persona_name(),who,r[2]]])
				b.social_stamp = stamp
				changed = true
				break
	if trust(game) >= 4 and not h.mail.has("ash_candidate"):
		h.mail.ash_candidate = ["An entry in the margin","Your promises have been weighed. Beside your name the secretary has pencilled two words: potential initiate. The place for a sponsor's signature is still blank."]
		return true
	if b.get("ash_stamp") == stamp: return changed
	for batch in [CODES,FAVORS]:
		for id in batch:
			var spec: Array = batch[id]
			if rank >= spec[0] and not h.mail.has("ash_"+id) and (batch == CODES or request_slot(game)):
				h.mail["ash_"+id] = [spec[1],spec[2]]
				b.ash_stamp = stamp
				return true
	return changed

static func trust(game) -> int:
	return book(game).favors.values().count("done") * 2

static func status(game,id: String) -> String:
	return book(game).favors.get(id,"offered")

static func answer(game,id: String,choice: String) -> bool:
	if not enabled(game) or not id in FAVORS or not game.apartment().mail.has("ash_"+id): return false
	var old := status(game,id)
	if old == "offered" and choice == "accept": book(game).favors[id] = "accepted"
	elif old in ["offered","accepted","learned"] and choice == "decline": book(game).favors[id] = "declined"
	elif old == "learned" and id == "last_collection" and choice == "send": book(game).favors[id] = "done"
	else: return false
	return true

static func entry(game,id: String) -> String:
	match status(game,id):
		"accepted": return FAVORS[id][3]
		"learned": return "Edna said quarter past two. The time is still yours to send or keep."
		"done": return FAVORS[id][4]
		"ignored","expired": return "No reply was sent. The sender has withdrawn the request."
		"declined": return "You declined the request. The envelope is filed away."
	return "The sender is waiting for your answer."

static func result(game,place: int) -> void:
	game.Overseas.count_deal(game)
	Supporters.finish(game,place)
	if enabled(game) and game.revisit_level > 0 and game.venue().id == "cellar" and place > 1 and status(game,"spare_chair") == "accepted":
		book(game).favors.spare_chair = "done"

static func contact(game) -> String:
	if not enabled(game): return ""
	match str(game.venue().id):
		"jazz":
			if status(game,"grey_umbrella") == "accepted": return "grey_umbrella"
		"carriage":
			if status(game,"last_collection") == "accepted": return "last_collection"
	return ""

static func visit_contact(game,id: String) -> String:
	if id.is_empty() or contact(game) != id: return ""
	if id == "grey_umbrella":
		book(game).favors[id] = "done"
		return "Otto sets a grey umbrella between your shoes. A gloved hand takes it from the far side of the settle. ‘They wanted to see if you'd come yourself,’ he says."
	book(game).favors[id] = "learned"
	return "Edna looks down the carriage. ‘Quarter past two. That's when I send the boy with the returns. Keep it between us. He walks back alone.’"

# A private room has its own use for a gesture first seen on the public circuit.
const SETTINGS := {
	"linen_fold":{"room":1,"source":"cellar","note":"Ida folded the cloth seven times. The laundry chit is pricked through where the price belongs.","title":"The linen count","question":"The steward lays six napkins beside the silver. One is still folded in his hand. ‘Shall I send the spare back downstairs?’","gesture":"Fold the seventh over the house counter.","ordinary":"Send it down with the clean linen.","result":"The steward wraps the counter and puts it in the kitchen hatch. A woman in her working apron takes a supper out through the yard. He enters six covers.","passed":"The spare goes downstairs. The steward enters six covers and shuts the hatch."},
	"empty_glass":{"room":3,"source":"jazz","note":"Otto left one glass mouth-down all through the rush. The same glass is drawn on the coaster.","title":"One more glass","question":"The waiter counts the gallery places. One name card is tucked under a water glass. ‘Shall I lay this place as well?’","gesture":"Set the last glass mouth-down.","ordinary":"Leave the glass upright.","result":"The waiter slips the place card into his cuff. Later, someone takes that chair. When the steward asks for the list, the line is blank.","passed":"The waiter rights the place card. The steward copies the name before the chairs fill."},
	"short_bell":{"room":5,"source":"carriage","note":"Edna put a blank ticket in the rack at the short bell. The timetable mentions two rings.","title":"The returns bell","question":"A page waits with two envelopes. One holds the signed score. The other is empty. From the landing comes a single short ring. ‘Which goes first?’","gesture":"Hand over the empty envelope. Keep the score for the long bell.","ordinary":"Send the signed return by the usual messenger.","result":"The page takes the empty envelope past the man on the landing. At the long ring the scorer puts the real return straight into the postbag.","passed":"The messenger signs for the score and takes it past the man on the landing."}
}

const SERVICE_MARKS := {
	"linen_fold":"The laundry chit is stamped ‘Executive Lounge’. Under covers, somebody has written six and folded the seventh line underneath.",
	"empty_glass":"There’s a drinks order on the other side of the coaster. ‘Archive Vault, private table.’ One place has been rubbed out.",
	"short_bell":"The violet seven matches the one on the Vault of Claims timetable. The first collection has no name against it."
}

static func observe_setting(game) -> void:
	if not enabled(game): return
	for id in SETTINGS:
		if game.venue().id==SETTINGS[id].source:
			var seen: Dictionary=book(game).get_or_add("observed_signs",{})
			if not seen.has(id):
				seen[id]=game.apartment().night
				if game.save()!=OK: seen.erase(id)
			return

static func setting(game) -> String:
	var duel: Dictionary=game.state.get("visitor_duel",{})
	if not duel.get("restricted",false) or duel.has("annex") or duel.get("round",0)!=1 or not game.state.result.is_empty(): return ""
	for id in SETTINGS:
		if duel.get("room",-1)==SETTINGS[id].room and not book(game).get("settings",{}).has(id): return id
	return ""

static func knows_gesture(game,id: String) -> bool:
	var seen: Dictionary=book(game).get("observed_signs",{})
	return seen.has(id) and game.apartment().read.has("ash_"+id) and int(game.apartment().night)>=int(seen[id])+2

static func lay_place(game,id: String,gesture: bool) -> bool:
	if id=="" or id!=setting(game) or (gesture and not knows_gesture(game,id)): return false
	var receipts: Dictionary=book(game).get_or_add("settings",{})
	receipts[id]=gesture
	if game.save()==OK: return true
	receipts.erase(id)
	return false

static func tell(game) -> String:
	if not enabled(game): return ""
	match str(game.venue().id):
		"cellar":
			return "Ida folds the bar cloth again. ‘Seventh one's the house's.’ She catches herself and uses it to take a hot dish off the stove."
		"jazz":
			return "Otto turns one glass mouth down. All through the rush he washes the others round it."
		"carriage":
			return "At the short bell Edna slips a blank ticket into the empty rack. She pockets the next one when the long bell sounds."
	return ""

static func available(game,who: String) -> bool:
	return enabled(game) and not (who == "Hettie Pike" and game.Harbour.away(game)) and who in REGULARS and game.venue().id == REGULARS[who][1] and maxi(book(game).rank,game.tailor_progress()) >= REGULARS[who][0] and game.at_night_post(who,game.venue().id)

static func phase(game,who: String) -> String:
	if game.Household.distant(game,who): return "professional"
	var person: Dictionary = book(game).people.get(who,{})
	var bond: String = person.get("bond","new")
	if who == "Mabel Reed" and game.Ninth.active(game):
		return "meeting" if bond == "invited" and game.apartment().mail.has("date_"+who) else bond
	if person.get("date_declined",false) and bond == "invited": return "date_declined"
	if who in DATES and bond in ["new","invited","romance"] and game.Household.resident(game)!=who and not game.Relationships.may_court(game,who): return "acquainted"
	if bond in ["romance","invited"] and (game.Asylum.partner(game) or (game.Household.resident(game)!="" and game.Household.resident(game)!=who)): return "friend"
	if bond == "invited" and game.apartment().mail.has("date_"+who): return "meeting"
	return bond

static func mabel_parted(game) -> bool:
	if not game.Ninth.active(game): return false
	var history: Array = game.Household.book(game).get("history",{}).get("Mabel Reed",[])
	return not history.is_empty() and history.back().event == "parted"

static func speak(game,who: String,choice: String) -> String:
	if not available(game,who) or game.Household.distant(game,who): return ""
	var old := phase(game,who)
	if choice=="romance":
		if old != "meeting": return ""
		var result: String = game.Household.approach(game,who,true)
		return DATES[who][3] if result == "welcomed" else result
	if old=="acquainted" and choice in ["yes","friend"]:
		book(game).people[who]={"bond":"friend","night":game.apartment().night,"met":game.apartment().night}
		return DATES[who][4]
	if who in Supporters.FANS:
		var response := Supporters.talk(game,who,choice)
		if response != "": return response
	if old == "new" and choice in ["yes","pass"]:
		var bond := "private" if choice == "pass" else ("invited" if who in DATES else "friendly")
		book(game).people[who] = {"bond":bond,"night":game.apartment().night}
		if game.Ninth.active(game) and who == "Mabel Reed" and choice == "yes":
			return "Dip it halfway. That’s enough for the full stroke. I’ll tell you about the picture I’m doing when the queue’s gone."
		return "Of course. I'll give you room." if choice == "pass" else REGULARS[who][5]
	if old == "meeting" and choice == "friend":
		book(game).people[who].bond = choice
		book(game).people[who].met = game.apartment().night
		return DATES[who][4]
	return ""

static func greeting(game,who: String) -> String:
	if game.Household.distant(game,who): return game.Household.professional_line()
	if game.Ninth.active(game) and who == "Mabel Reed":
		if phase(game,who) == "new":
			return "You’re the first player who looked at the board from all the way across the room. I’m about to paint tomorrow’s fixtures. Would you hold this end up?"
		if mabel_parted(game):
			return "I’ve got your match name right this time. Give me another evening before you ask me up for tea."
		if game.Household.resident(game) == who:
			return "The coat hook at home’s coming loose. I’ve put your coat on mine till I can find the screwdriver. It can stay there after if you like."
	if phase(game,who)=="acquainted":
		return "Mind the wet paint. The new fixtures go up in ten minutes." if who=="Mabel Reed" else "Come to the matinee. I’ve saved a whole reel for the circuit results."
	if who in Supporters.FANS:
		var memory := Supporters.recall(game,who)
		if memory != "": return memory
	match phase(game,who):
		"new": return REGULARS[who][3]
		"meeting","romance","friend":
			if DATES.has(who): return DATES[who][{"meeting":2,"romance":5,"friend":6}[phase(game,who)]]
		"private": return "They acknowledge you with a nod and leave you to your game."
	return REGULARS[who][6]

static func notes(game) -> Array:
	var lines := []
	if not enabled(game): return lines
	var ledger := book(game)
	for id in SETTINGS:
		if ledger.get("settings",{}).has(id):
			lines.append(SETTINGS[id].title+" · "+(SETTINGS[id].result if ledger.settings[id] else SETTINGS[id].passed))
		elif ledger.get("observed_signs",{}).has(id) and game.apartment().read.has("ash_"+id):
			lines.append("In the margin · "+str(SETTINGS[id].note))
	var diary: String = game.Harbour.diary(game)
	if diary != "": lines.append(diary)
	for who in REGULARS:
		if who in Supporters.FANS:
			var lead := Supporters.note(game,who)
			if lead != "": lines.append(lead)
		if not game.apartment().mail.has("stand_"+who): continue
		match phase(game,who):
			"new": lines.append("%s asked after you at the %s bar." % [who,REGULARS[who][2]])
			"invited": lines.append(who+" promised to write. Check your post after a night's rest.")
			"meeting": lines.append(who+" is waiting at the "+REGULARS[who][2]+" bar.")
	for id in FAVORS:
		if status(game,id) in ["accepted","learned"]: lines.append(FAVORS[id][1]+" · "+entry(game,id))
	return lines

static func rail(game) -> String:
	if not enabled(game): return ""
	if game.Harbour.away(game) and (game.venue().id == "cellar" or Supporters.expected(game,"Hettie Pike")): return "Hettie’s usual place is empty. Her neighbour has chalked a message on her stool: At Elsie’s first fixture."
	var watcher := Supporters.spectator(game)
	if watcher != "": return Supporters.rail_line(game,watcher)
	for who in REGULARS:
		if available(game,who):
			if phase(game,who) in ["new","meeting"]:
				if who in Supporters.FANS and Supporters.record(game,who).get("passed",0) == 1:
					return "%s glances at the clock by the bar. There's still time for a word before their shift." % who
				return "%s catches your eye from the bar and draws out the empty stool." % who
	var rank := int(book(game).rank)
	match str(game.venue().id):
		"boiler":
			if rank >= 1: return "One of the fitters mouths your name. His mate pulls a pencil from behind his ear and writes it on his cuff."
		"jazz":
			if rank >= 4: return "The pianist plays four bars while the caller announces your name. Two women at the back whistle the tune back at him."
		"casino":
			if rank >= 7: return "A row of scorebooks opens as you take your chair. A little boy at the rope has already written your name in his best hand."
		"host":
			if rank >= 10: return "You hear the crowd outside before you see a single card. The doorman leans his ear to the wood. ‘They're singing your name to the wrong tune again.’"
	return ""
