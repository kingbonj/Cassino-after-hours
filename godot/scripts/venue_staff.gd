extends RefCounted

var roster: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/venue_staff.json"))

var conversations: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/personal_conversations.json"))

var accounts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/service_testimony.json"))

func site(game) -> String:
	var duel: Dictionary = game.state.get("visitor_duel", {})
	if duel.get("tide", -1) >= 2:
		return "observatory"
	var annex: String = duel.get("annex",duel.get("local_qualifier",""))
	if not annex.is_empty(): return game.Circuit.ANNEXES[annex][0]
	if duel.has("room"):
		return game.Circuit.ROOMS[duel.room][0]
	return game.venue().id

func crew(game) -> Dictionary:
	if game.Ladder.at_asylum(game): return game.Ladder.asylum().staff
	var room := site(game)
	var staff: Dictionary = roster[room]
	if room != "observatory" or game.is_classic(): return staff
	var shift := staff.duplicate()
	for role in ["bar","server"]:
		shift[role] = game.NightRoster.Weekly.duty_actor(game,room,role,game.apartment().night)
	return shift

func workplace(game) -> String:
	var room := site(game)
	if room == "observatory": return room
	for venue: String in game.Circuit.ANNEXES:
		if game.Circuit.ANNEXES[venue][0] == room: return venue
	for district in game.Circuit.ROOMS.size():
		if game.Circuit.ROOMS[district][0] == room: return game.Circuit.DISTRICTS[district][0]
	return room

# The rail is reachable from the venue floor. A conversation there grants no private seating.
func private_rooms(game,site: String) -> Array:
	var rooms: Array = []
	if game.Circuit.ANNEXES.has(site): rooms.append(game.Circuit.ANNEXES[site][0])
	var district: int = game.Circuit.district(site)
	if district >= 0 and game.Circuit.DISTRICTS[district][0] == site:
		rooms.append(game.Circuit.ROOMS[district][0])
	return rooms

func private_contacts(game,site: String) -> Array:
	var contacts: Array = []
	for room in private_rooms(game,site):
		var people: Dictionary = roster.get(room,{})
		if not people.is_empty(): contacts.append_array([people.bar,people.server])
	return contacts

func private_contact_room(game,site: String,actor: String) -> String:
	for room: String in private_rooms(game,site):
		var people: Dictionary = roster.get(room,{})
		if actor in [people.get("bar"),people.get("server")]: return room
	return ""

func career(game) -> bool:
	return game.story_available() and not game.state.get("practice", false)

func ledger(game) -> Dictionary:
	return game.progress(game.state.color).get_or_add("bar_ledger", {})

func address(game, room: String) -> String:
	for chapter in game.content.chapters:
		for venue in chapter.venues:
			if venue.id == room: return venue.name
	return "Tide Observatory" if room == "observatory" else room

func receipt_lead(game) -> String:
	var stops: Array = ledger(game).get("band_stops",[])
	var desk := "Otto at the Blue Note bar"
	if stops.size() >= 2:
		return "Otto’s band receipts · Both houses signed. Return to %s and choose Bring back the two receipts." % desk
	var first := "Tip a server after a drink is delivered in two different houses outside the Blue Note."
	if not stops.is_empty(): first = "%s signed the first receipt. Tip after delivery at one other house outside the Blue Note." % address(game,stops[0])
	return "Otto’s band receipts · %s Then take the receipts to %s." % [first,desk]

func deliveries(game) -> int:
	return game.drink_state().servings.filter(func(glass): return glass.status != "pending" and (glass.get("order", false) or glass.source == crew(game).bar)).size()

func delivered(game) -> bool:
	return deliveries(game) > 0

func ticket(game) -> bool:
	return game.drink_state().servings.any(func(glass): return glass.status == "pending" and (glass.get("order", false) or glass.source == crew(game).bar))

func comp_id(game) -> String:
	if not crew(game).get("comp", false):
		return ""
	for drink in game.drinks.content.drinks:
		if game.drinks.available(game.venue().id, drink) and game.drinks.unlocked(game.profile, drink) and drink.cost <= 5:
			return drink.id
	return ""

# Each lead belongs to a bar that would plausibly send someone to that address.
const LOCAL_LEADS := {
	"cellar": {
		"asylum": ["Where does the band play after closing?", "The Asylum. Follow the brass canopy off the circuit road. The Voermans keep the dance floor open every night."],
		"reading": ["Where do the old players keep their scorebooks?", "Edwin Glass keeps them at the Mariners’ Reading Room. He’ll lend you the old books if you ask in person."],
		"hotel": ["Where do the packet crews stay?", "Ask Vera at the Packet House. The crews leave their duplicate score slips with her before they sail."],
	},
	"boiler": {
		"asylum": ["Where do the fitters go on their night off?", "The Asylum, under the brass canopy. You can go in for the music any evening. The gallery takes invitations."],
		"whaling": ["Who still works at the old whaling station?", "May Salter keeps an eye on the old whaling station. Turn down the slip past the last oil shed."],
		"ward": ["Where did the injured fitter go?", "Ward Seven at the Harbour Infirmary. Juno runs the visiting table. Take the side entrance by the steps."],
		"tesla": ["Where did the borrowed pressure gauge go?", "Nikola Tesla asked to borrow a pressure gauge. I took it round to Tesla’s Generating Room. He’s got visiting hours chalked on the gate if you fancy seeing what he’s done with it."],
	},
	"billiards": {
		"asylum": ["Where’s the club with the brass canopy?", "That’s the Asylum. The Voermans run it. Try the dance floor first. The porter keeps a separate list for the card room."],
		"cinema": ["Where can I see the match films?", "Julian Bellis runs the picture house. He sometimes puts the Cassino reels on after the main picture."],
		"wire": ["Where do they broadcast the scores?", "Circuit Wire Studio. Mae Orr reads the late scores there. She can show you how they reach the wireless."],
	},
	"lock-in": {
		"asylum": ["Where’s still open when you turn the key?", "Try the Asylum. You’ll hear their band as soon as you come round the corner. They open every evening."],
		"light": ["Who keeps the harbour light?", "Silas Wick keeps Widow’s Light. Ask him about the old watch book when the tender is running."],
	},
	"carriage": {
		"press": ["Where do the newspaper proofs go?", "The printer sends them to H. P. Lovecraft at Lovecraft’s Press Lodgings. Look for the unlit stair beside the press door. He takes visitors before the late copy goes down."],
	},
}

func options(game, server: bool) -> Dictionary:
	if game.is_classic() or not game.drinks_enabled(): return {}
	var staffer: String = crew(game).server if server else crew(game).bar
	if game.Social.refuses(game,staffer): return {}
	var choices := {}
	if server:
		if crew(game).has("background"): choices["background"] = "How did you come to work here?"
		if ticket(game):
			choices["ticket"] = "Ask about your order"
		var known_regular: bool = career(game) and game.relationship_value(crew(game).server) >= 8
		if (delivered(game) or known_regular) and not game.state.get("awaiting_seat",false):
			choices["advice"] = "Ask how to play this table"
	else:
		choices["rumour"] = "What happened here?"
		var bar: String = crew(game).bar
		if career(game) and not game.Household.distant(game,bar) and preload("res://scripts/rumours.gd").available(game,bar):
			for destination: String in LOCAL_LEADS.get(site(game),{}):
				var known: bool = game.Asylum.discovered(game) if destination == "asylum" else game.Town.discovered(game,destination)
				if not known: choices["address/"+destination] = LOCAL_LEADS[site(game)][destination][0]
	if not game.is_classic() and not game.state.get("practice",false) and game.state.result.is_empty():
		var account: String = game.circuit_file().get("service_accounts",{}).get(site(game),"")
		if not server and account == "": choices["account"] = "What did you see at work?"
		if server and account == "started": choices["account"] = "Compare your account with the bar copy"
		if account == "signed" and not game.story_available(): choices["copy"] = "Who should hear your signed account?"
	if game.Household.distant(game,crew(game).server if server else crew(game).bar):
		choices.erase("background")
		choices.erase("advice")
		return choices
	var fitting: Array = game.Wardrobe.ALTERATIONS.get(site(game),[])
	if not server and career(game) and not fitting.is_empty() and game.apartment().outfit == fitting[0] and not game.apartment().get("alterations",{}).has(str(fitting[1])):
		choices["alteration"] = fitting[2]
	if not career(game) or game.state.turn != 0 or not game.state.result.is_empty():
		return choices
	var room := site(game)
	var book := ledger(game)
	var credits: int = game.progress(game.state.color).credits
	if server:
		if not game.state.get("awaiting_seat",false) and delivered(game) and credits >= 2 and not game.drink_state().has("staff_tip") and game.state.players.slice(1).any(func(p): return not p.hand.is_empty()):
			choices["tip"] = "Tip 2 credits · Ask for a look"
		return choices
	var drink := comp_id(game)
	if drink != "" and not room in book.get("comps", []) and game.drink_state().servings.is_empty() and game.remaining_drink_turns() > int(game.drinks.index[drink].delay):
		choices["comp"] = "%s on the house" % game.drinks.index[drink].name
	if room == "jazz" and not game.profile.get("band_voucher_paid", false) and not book.get("band_withdrawn",false):
		if not book.has("band_stops"):
			choices["quest"] = "Who paid the band?"
		elif book.band_stops.size() >= 2:
			choices["voucher"] = "Bring back the two receipts"
		else:
			choices["reminder"] = "Ask about the missing receipts"
	if crew(game).has("stock") and game.drink_state().has("staff_tip") and not book.get("cabinet", {}).has(room):
		var stock: Dictionary = crew(game).stock
		choices["inspect"] = "Inspect · " + stock.name
		if credits >= stock.price:
			choices["buy"] = "Buy · %d credits" % stock.price
		if game.drink_vouchers() > 0:
			choices["barter"] = "Barter · 1 drinks voucher"
	return choices

# These answers have no rewards or decisions. A change on the cloth can
# give a familiar question a new answer.
func information(game, staff: Dictionary, action: String) -> String:
	match action:
		"background": return staff.get("background","")
		"ticket": return "I have your ticket. %s" % staff.offer
		"advice":
			for point_card in [["♦10","Big Cassino"],["♠2","Little Cassino"]]:
				if game.state.table.any(func(card): return card.get("id","") == point_card[0]):
					return staff.advice + " Look there now. " + point_card[1] + " is loose on the cloth."
			return staff.advice
		"inspect": return "%s. House rules forbid it on the floor. %d credits or one drinks voucher. You can take it home and file what you find." % [staff.stock.name, staff.stock.price]
	return ""

func respond(game, server: bool, action: String) -> String:
	if not options(game, server).has(action):
		return ""
	var staff := crew(game)
	var room := site(game)
	var fact := information(game,staff,action)
	if not fact.is_empty(): return fact
	if action.begins_with("address/"):
		var id := action.trim_prefix("address/")
		var rumour := preload("res://scripts/rumours.gd").ask(game,staff.bar,id)
		if not rumour.get("filed",false): return rumour.get("line","Ask me another evening.")
		return LOCAL_LEADS[room][id][1] + " Look on your World Map."
	match action:
		"copy":
			var witness: String = accounts[room].witness
			return "We both signed. Look for “%s” under Threads in your journal when you return to the public circuit." % game.statements.cases[witness].title
		"account":
			var records: Dictionary = game.circuit_file().get_or_add("service_accounts",{})
			var previous: String = records.get(room,"")
			records[room] = "signed" if server else "started"
			if game.save() != OK:
				if previous == "": records.erase(room)
				else: records[room] = previous
				return "The account could not be saved. Try again."
			var note: Dictionary = accounts[room]
			if not server: return note.bar
			var district: int = game.statements.cases[note.witness].district
			var lead := "Journal → Threads → " + str(game.statements.cases[note.witness].title)
			if not game.story_available(): lead = "Return to your public table, then check the signed account under Threads in your journal."
			elif not game.statements.available(game,note.witness): lead += " opens at campaign table %d." % game.statements.opening_level(game,district)
			return note.server + "  •  " + lead
		"rumour":
			if career(game) and game.state.turn == 0 and game.state.result.is_empty():
				var visited: Dictionary = game.profile.get_or_add("bartender_advice",{})
				if not visited.has(room):
					visited[room] = true
					if game.advice_rng.randf() < game.ADVICE_BAR_CHANCE:
						game.grant_advice_voucher()
						return staff.rumour + " Here, take my move voucher. When a hand gives you trouble, show this at the table."
			return staff.rumour
	var book := ledger(game)
	match action:
		"alteration":
			var request: Array = game.Wardrobe.ALTERATIONS[room]
			game.apartment().get_or_add("alterations",{})[str(request[1])] = true
			var garment: Array = game.Wardrobe.CLOTHES[request[1]]
			game.QuestRewards.offer(game,"garment",str(request[1]),garment[0],game.Wardrobe.USE[garment[3]]+" Wear after clearing table %d." % garment[1],staff.bar)
			var fitting: String = "The tailor can fit it after you clear table %d." % garment[1] if game.tailor_progress() < garment[1] else "The fitting is finished."
			game.Tide.note(game,"outfit_" + room,garment[0],request[3] + " " + fitting)
			return request[3] + " It's listed as “%s” on the tailor's ticket. " % garment[0] + fitting
		"tip":
			var rivals: Array = game.state.players.slice(1).filter(func(p): return not p.hand.is_empty())
			var rival: Dictionary = rivals[0]
			var card: Dictionary = rival.hand[0]
			game.progress(game.state.color).credits -= 2
			game.drink_state().staff_tip = true
			game.apartment().get_or_add("service_friends", {})[staff.server] = true
			var line := "Just now, %s was holding %s. Watch what you leave on the cloth." % [rival.name, game.Rules.card_name(card)]
			if book.has("band_stops") and not book.get("band_withdrawn",false) and room != "jazz" and not room in book.band_stops and book.band_stops.size() < 2:
				book.band_stops.append(room)
				line += " Here’s our band receipt for Otto, too."
			if staff.has("stock"):
				line += " Ask %s what’s under the bar." % staff.bar
			return line
		"comp":
			book.get_or_add("comps", []).append(room)
			var id := comp_id(game)
			game.drinks.add(game.drink_state(), id, staff.bar, int(game.drinks.index[id].delay))
			game.drink_state().servings.back()["house_tab"] = true
			return "Put your coins away. I’ll send the %s over with %s." % [game.drinks.index[id].name, staff.server]
		"quest","reminder":
			book.get_or_add("band_stops", [])
			return "They claim we played for nothing. Tip the servers after delivery in two other houses and ask for their band receipts. Bring both to me for a drinks voucher. You’ve brought in %d of two." % book.band_stops.size()
		"voucher":
			game.profile.band_voucher_paid = true
			game.QuestRewards.offer(game,"voucher","band_receipts","Drinks voucher","Redeem this at the bar for a drink.",staff.bar)
			return "Two rooms, two paid engagements. That settles what the band was owed. Here’s your voucher. Order something worthwhile."
		"buy","barter":
			if action == "buy":
				game.progress(game.state.color).credits -= int(staff.stock.price)
			else:
				game.profile.drink_vouchers = game.drink_vouchers() - 1
			book.get_or_add("cabinet", {})[room] = staff.stock.name
			return "%s · %s You’ve filed it in your apartment journal." % [staff.stock.name, staff.stock.finding]
	return ""
