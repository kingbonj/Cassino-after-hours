extends RefCounted

const CAN_END := ["new","friendly","awaiting","coming","private","watched","parcel","club","member"]

const FANS := {
	"Hettie Pike": {
		"site":"boiler", "fixture":"Boiler Room", "home":"Copper Cellar",
		"request":"Elsie can mind the copper for one evening. Would you like me on the rail at the Boiler Room? Say yes and I'll put my good shoes aside. — Hettie",
		"rail":"Hettie is standing on tiptoe at the Boiler Room rail. Between plays she copies the table onto the back of a laundry ticket for the women on shift.",
		"gift":"an embroidered scorecloth", "parcel":"Six of us took a corner of the cloth and stitched until the corners met. That crooked spade is mine. Bring it to the Copper Cellar and we'll give you the first square on our new board.",
		"choices":["Give the first square to Elsie on the late shift.","Sign the square for all six women."],
		"endings":["Elsie holds the chalk like a cigarette. ‘My name? Up there?’ On Monday the afternoon shift brings their children in to see it.","Hettie stretches your cloth above the slate. Six sets of initials go under yours. Nobody at the laundry has to ask whose board it is."],
		"hurt":"Hettie shuts the scorebook on her pencil. ‘You could've just said no.’ Next time you see the laundry women, they're keeping score for themselves.",
		"missed":"‘I had to tell Elsie something when she offered me her shift. I told her you were busy.’ Hettie keeps her eyes on the washing list.",
		"peace":"She shifts the basket so you can sit. ‘Tell me what happened in the last hand, then. Just between us this time.’"
	},
	"Dev Malik": {
		"site":"jazz", "fixture":"Blue Note", "home":"Green Rail",
		"request":"I can swap the late car for a seat at the Blue Note. Would you mind me coming along with a pencil? There'll be questions upstairs on the last tram. — Dev",
		"rail":"Dev has taken the end stool at the Blue Note. When a spectator blocks his view, he checks the capture with his neighbour before punching it into his ticket.",
		"gift":"a conductor's punched score ticket", "parcel":"Read the holes against the lamp. That's your deal, one stop at a time. Bring the ticket to the Green Rail. The upstairs passengers want you to chair their first post-match argument.",
		"choices":["Give the floor to the passenger who counted the spades.","Let the new conductor lay the deal out first."],
		"endings":["A woman in a floury apron lays down the last spade. Half the room counts again. Dev prints her account on the back of Sunday's fixture sheet.","The new conductor loses his place. You lend him the punched ticket. He finds the turn himself, and the whole upstairs deck stamps its feet."],
		"hurt":"Dev unpins the fixture from his lapel. ‘Fair enough. Didn't realise you thought we were a nuisance.’ He turns to the next passenger.",
		"missed":"‘Kept a man waiting to swap shifts. Couldn't do that twice.’ Dev folds last week's fixture into the lining of his cap.",
		"peace":"‘You can sit upstairs any time.’ He taps the empty seat. ‘No pencil this time. Just tell me how it felt.’"
	}
}

const AWAY := {
	"Hettie Pike":{
		"salon":["Hettie has scrubbed the copper off her hands for the Velvet Salon. She waves once, then goes back to marking the builds on her cuff.","We tried velvet over the laundry slate. It picked up every bit of lint in the place. The girls made me promise to send their love."],
		"casino":["Hettie and Elsie have squeezed in behind the Glass Palace rope. Elsie is holding the chalk this evening.","Elsie got the Palace scores up before the first wash came out. Two customers came back for collars they'd already collected, just to read them."]
	},
	"Dev Malik":{
		"carriage":["Dev is out of uniform at the Night Mail. You recognise him by the way he counts the occupied seats before he takes his own.","A porter borrowed our punched ticket on the Night Mail. Now the railway men want to play the tram men on their half-day."],
		"vault":["Dev is keeping count at the Counting Room on the back of a cancelled fare. A clerk discreetly looks over his shoulder.","I gave the upstairs passengers the Counting Room deal. We were still arguing about the spades when we got back to the depot."]
	}
}

const AWAY_EVENINGS := {
	"Hettie Pike": {2:"salon",6:"casino"},
	"Dev Malik": {1:"carriage",3:"vault"}
}

static func away_fixture(game,who: String) -> String:
	var fan := record(game,who)
	if fan.get("bond","") != "member" or fan.has("dispatch"): return ""
	var site: String = AWAY_EVENINGS[who].get(game.Week.weekday(game.apartment().night),"")
	return site if not site.is_empty() and site not in fan.get("visited",[]) and game.Week.open(site,game.apartment().night) else ""

static func record(game, who: String) -> Dictionary:
	return game.Following.book(game).people.get(who, {})

static func gift_tooltip(game,who: String, gift: String) -> String:
	var person := record(game,who)
	var use := "Take it to the Copper Cellar and speak to Hettie Pike about the first square on the score board." if who == "Hettie Pike" else "Take it to the Green Rail and speak to Dev Malik about the passengers’ post-match discussion."
	if person.has("account"): use = person.account
	elif person.get("bond","") in ["retired","hurt","private"]: use = "You kept the gift after parting company."
	return "%s\nGift from %s\n%s" % [gift,who,use]

static func sync(game) -> bool:
	var home: Dictionary = game.apartment()
	var changed := false
	for who in FANS:
		var p := record(game,who)
		var fan: Dictionary = FANS[who]
		var key := "fan_fixture_" + str(who)
		if p.has("dispatch"):
			var site: String = p.dispatch
			home.mail["fan_away_"+str(who)+"_"+site] = [who+" · After the match",AWAY[who][site][1]]
			p.erase("dispatch")
			changed = true
		match str(p.get("bond","")):
			"friendly":
				if home.night > int(p.get("night",0)) and game.Following.request_slot(game):
					p.bond = "awaiting"
					p.deadline = int(home.night) + 3
					home.read.erase(key)
					home.mail[key] = [who+" · A seat at the "+fan.fixture,fan.request+"\n\nPlease get word to me before night %d so I can arrange cover." % p.deadline]
					changed = true
			"awaiting":
				if home.night >= p.deadline:
					p.bond = "missed"
					changed = true
			"watched":
				var account := "You finished first." if p.place == 1 else "I stayed right to the count. You finished in place %d." % p.place
				home.mail["fan_parcel_"+str(who)] = [who+" · A parcel from the rail",account+" "+fan.parcel]
				p.bond = "parcel"
				changed = true
	return changed

static func answer(game, who: String, choice: String) -> bool:
	if not game.Following.enabled(game) or not FANS.has(who): return false
	var p := record(game,who)
	if p.get("bond") == "awaiting" and game.apartment().night < p.deadline:
		if choice == "welcome": p.bond = "coming"
		elif choice == "space": p.bond = "private"
		else: return false
		return true
	if p.get("bond") == "parcel" and choice == "unwrap":
		return game.QuestRewards.offer(game,"fan",who,FANS[who].gift.trim_prefix("an ").trim_prefix("a ").capitalize(),FANS[who].parcel,who)
	return false

static func expected(game,who: String) -> bool:
	var p := record(game,who)
	var site: String = game.venue().id
	if p.get("bond") == "coming": return site == FANS[who].site and game.Week.open(site,game.apartment().night)
	return site == away_fixture(game,who)

static func spectator(game) -> String:
	if game.Following.enabled(game):
		for who in FANS:
			if who == "Hettie Pike" and game.Harbour.away(game): continue
			if expected(game,who) and game.at_night_post(who,game.venue().id): return who
	return ""

static func rail_line(game,who: String) -> String:
	if record(game,who).get("bond") == "member": return AWAY[who][game.venue().id][0]
	return FANS[who].rail

static func finish(game, place: int) -> void:
	if not game.Following.enabled(game): return
	for name in FANS:
		if not game.Following.available(game,name) or not game.apartment().mail.has("stand_"+str(name)): continue
		var waiting := record(game,name)
		if waiting.get("bond","new") != "new": continue
		waiting.passed = int(waiting.get("passed",0)) + 1
		if waiting.passed >= 2: waiting.bond = "unmet"
		game.Following.book(game).people[name] = waiting
	var who := spectator(game)
	if who != "":
		var p := record(game,who)
		if p.get("bond") == "member":
			var site: String = game.venue().id
			p.get_or_add("visited",[]).append(site)
			p.dispatch = site
		else:
			p.bond = "watched"
			p.place = place

static func talk(game,who: String,choice: String) -> String:
	var p := record(game,who)
	var old: String = p.get("bond","new")
	var fan: Dictionary = FANS[who]
	if choice == "reject" and old in CAN_END:
		p.bond = "hurt"
		p.erase("dispatch")
		game.Following.book(game).people[who] = p
		return fan.hurt
	if choice == "retire" and old in ["club","member"]:
		p.bond = "retired"
		p.erase("dispatch")
		return "Hettie pats the folded cloth. ‘Keep it. You gave us a good evening.’" if who == "Hettie Pike" else "Dev touches his cap. ‘Keep the ticket. You know where to find the upstairs crowd.’"
	if choice == "reopen" and old == "private":
		# A postponed conversation opens again at the player's initiative.
		p.bond = "friendly"
		p.night = game.apartment().night
		return "I'd like that. I'll write when I've looked at the fixtures."
	if choice == "apologise" and old in ["missed","unmet"]:
		p.bond = "cordial"
		return fan.peace
	if choice in ["first","second"] and old == "club":
		var pick := int(choice == "second")
		p.bond = "member"
		p.account = fan.endings[pick]
		return p.account
	return ""

static func note(game,who: String) -> String:
	var p := record(game,who)
	var fan: Dictionary = FANS[who]
	match p.get("bond",""):
		"awaiting": return "Reply in Post before night %d if you'd like %s to watch." % [p.deadline,who]
		"coming": return who+" has saved a seat for your next public match at the "+fan.fixture+"."
		"unmet": return who+" stopped waiting by the bar. You can still introduce yourself at the "+fan.home+"."
		"missed": return "The shift swap fell through. You can still speak to "+who+" at the "+fan.home+"."
		"watched": return who+" stayed for the count. Check your post at home."
		"parcel": return "A parcel from "+who+" is waiting in Post."
		"club": return "Take "+str(p.gift)+" to "+who+" at the "+fan.home+" bar."
		"retired","hurt":
			if p.has("gift"): return "You kept "+str(p.gift)+". "+who+" has stepped back from your fixtures."
		"member":
			var account := "You kept "+str(p.gift)+". "+str(p.account)
			for day: int in AWAY_EVENINGS[who]:
				var site: String = AWAY_EVENINGS[who][day]
				if site not in p.get("visited",[]):
					account += " %s watches at the %s on %s evenings." % [who.get_slice(" ",0),game.staff.address(game,site).trim_prefix("The "),game.Week.DAYS[day]]
			return account
	return ""

static func recall(game,who: String) -> String:
	var p := record(game,who)
	var fan: Dictionary = FANS[who]
	match p.get("bond",""):
		"hurt": return "Hettie keeps her book closed when you come by." if who == "Hettie Pike" else "Dev folds his fixture sheet away and goes on talking to the other passengers."
		"unmet": return "Hettie tucks the scorebook into her coat. ‘I waited up twice. They need me back at the copper.’" if who == "Hettie Pike" else "Dev checks his watch. ‘The upstairs lot have gone on ahead. We waited twice.’"
		"missed": return fan.missed
		"retired": return "They greet you kindly and carry on with their own evening."
		"cordial": return "There's a seat for you beside the regulars. They keep the talk between friends now."
		"member": return p.account
		"club": return "Hettie spreads your cloth beneath the new slate. The women make room for you to choose who takes the chalk." if who == "Hettie Pike" else "Dev sets your punched ticket against the lamp. Two passengers raise their hands to speak. He leaves the chair to you."
		"coming","awaiting","watched","parcel": return note(game,who)
	return ""
