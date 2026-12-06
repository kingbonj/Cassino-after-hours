extends RefCounted

const Rules = preload("res://scripts/rules.gd")
const Voices = preload("res://scripts/spoken_text.gd")
const Trail = preload("res://scripts/table_trail.gd")
const Outlook = preload("res://scripts/table_outlook.gd")
const DISPLAY_MS := 2800
const MAX_PER_DEAL := 5
const RECENT_LINES := 8

# Keep voice variation independent of the shuffle and across visits in this session.
static var voice_rng := RandomNumberGenerator.new()
static var last_variant := {}

static var relationship_lines: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/table_relationships.json"))
static var banter: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/table_banter.json"))
const FAMILIAR_OPENERS = {
	"Nell":{"friend":"I kept you the chair without the wobble.", "rival":"I brought the exact fare this time."},
	"Kit":{"friend":"Best corner’s yours. I fixed it for you.", "rival":"I’ve taken the slack out since last time."},
	"Mara":{"friend":"Your cup’s in the usual place.", "distant":"Cut the cards. Leave the kitchen out of it."},
	"Jeanette Voerman":{"friend":"I saved you the chair closest to me.", "rival":"Same chair, darling. Different ending.", "distant":"Keep your eyes on the pack."},
	"Therese Voerman":{"friend":"I’ve set aside the hour for us.", "rival":"I’ve reviewed our previous account.", "distant":"We will settle this in cards."},
	"Nikola Tesla":{"friend":"I’ve been looking forward to our experiment.", "rival":"Same conditions. I revised my method."},
	"H. P. Lovecraft":{"friend":"Shall we play before my pencil wears out?", "rival":"I’ve written a different ending this time."},
	"The Host":{"friend":"Your chair has its own place now.", "rival":"Our last result is still in the register."}
}
const DISTANT_CLOSINGS = {
	"Mara":["The count stands. The rest is private.","Take the slip and go."],
	"Jeanette Voerman":["I won. That’s all the evening gets.","Take your winnings. Leave the chair."],
	"Therese Voerman":["The house takes the count.","Your payout is authorised."]
}

var plays := 0
var spoken := 0
var next_play := 0
var next_time := 0
var last_seat := 0
var heard := {}
var addressed := {}

# A witness reconstruction puts somebody else in the human chair.
static func personal_table(game) -> bool:
	return campaign_seats(game) and not game.friendly_match()

static func campaign_seats(game) -> bool:
	return not game.is_classic() and not game.state.get("practice",false) and game.state.get("visitor_duel",{}).get("perspective",-1) < 0

static func victories(game) -> Dictionary:
	var home: Dictionary = game.apartment()
	if not home.has("table_victories"):
		var previous := {}
		# Old public scorebooks count wins from the human player's perspective.
		for wallet: Dictionary in game.profile.colors.values():
			for actor: String in wallet.get("rivals",{}):
				for result: Dictionary in wallet.rivals[actor].get("results",{}).values():
					if result.get("won",0) > 0: previous[actor] = true
		for id: String in home.get("engagements",{}).get("wins",{}):
			if game.guests.cast.has(id): previous[game.guests.cast[id].name] = true
		home.table_victories = previous
	return home.table_victories

static func remember_private_win(game) -> void:
	var duel: Dictionary = game.state.visitor_duel
	if personal_table(game) and game.state.result == "guest_win" and not (duel.get("restricted",false) and duel.get("round",1) < duel.get("deals",3)):
		victories(game)[game.state.players[1].name] = true

static func relationship(game, actor: String, beaten: bool) -> String:
	if not relationship_lines.has(actor): return ""
	var id: String = game.private_games.actor_id(game,actor)
	var home: Dictionary = game.apartment()
	var file: Dictionary = game.circuit_file()
	var fan: String = home.get("following",{}).get("people",{}).get(actor,{}).get("bond","")
	var sister: bool = actor in game.Relationships.SISTERS
	var broken_promise: bool = actor == "Mara" and file.get("kitchen_promise") == "broken"
	var exposed: bool = game.statements.record(game,id).get("ending","") == "exposed"
	if broken_promise or exposed or game.Household.distant(game,actor) or fan in ["private","hurt","retired"]:
		return "distant"
	if actor == "Mara" and game.Ninth.mara_withholds_backing(game): return "wary"
	if sister:
		if game.Asylum.barred(game): return "distant"
		var sister_id: String = game.private_games.special_guest(game,actor)
		if game.Asylum.partner(game) or game.Asylum.trust(game,sister_id) >= 3: return "friend"
	if game.Household.resident(game) == actor: return "friend"
	var guest_id: String = game.private_games.special_guest(game,actor)
	var engagement: Dictionary = home.get("engagements",{})
	if not guest_id.is_empty() and engagement.get("wins",{}).has(guest_id) and engagement.get("topics",{}).get(guest_id,{}).size() >= 2:
		return "friend"
	var tier: int = game.Household.tier(game,actor)
	var visiting_friend: bool = home.get("company",{}).get("friends",{}).has(id)
	var service_friend: bool = home.get("service_friends",{}).has(actor)
	if tier >= 0 and (tier >= 3 or visiting_friend or service_friend or fan in ["friend","romance","member"]):
		return "friend"
	var standing := game.relationship_value(actor) as int
	var trust: int = file.get("people",{}).get(actor,{}).get("trust",0)
	if standing <= 3 or trust < 0: return "wary"
	if (standing >= 7 or trust >= 2) and tier >= 0: return "friend"
	if beaten: return "rival"
	return "wary" if tier < 0 else ""

# Each pair shares a disposition for the life of this custom fixture or series.
# Seat numbers also distinguish a custom player who uses a cast member’s name.
static func custom_relationship(game, seat: int, other: int) -> String:
	if seat == other: return ""
	var bonds: Dictionary = game.state.get_or_add("table_relationships",{})
	var key := "%d/%d" % [mini(seat,other),maxi(seat,other)]
	if not game.tournament_series().is_empty():
		var pair := [game.state.players[seat].name,game.state.players[other].name]
		pair.sort()
		key = JSON.stringify(pair)
	if not bonds.has(key): bonds[key] = ["friend","","rival","wary"][voice_rng.randi_range(0,3)]
	return bonds[key]

func phase_line(game, actor: String, beaten: bool, phase: String, seat := 1, other := 0) -> String:
	var voice: Array = banter.get(actor,["Shall we cut?","I win.","Well played."])
	var tone := ""
	if game.is_classic() and not game.state.get("practice",false):
		tone = custom_relationship(game,seat,other)
	elif campaign_seats(game) and other == 0:
		tone = relationship(game,actor,beaten)
	var index := {"open":0,"win":1,"loss":2}.get(phase,0) as int
	var plain: String = voice[index]
	var lines := [plain]
	if phase == "open":
		var written: String = FAMILIAR_OPENERS.get(actor,{}).get(tone,"")
		if written != "" and not game.is_classic(): lines = [written]
		elif tone == "friend": lines = [plain+" Good luck.",plain+" Sit by me."]
		elif tone == "rival": lines = [plain+" Feeling lucky?",plain+" My turn tonight."]
	elif phase == "tie":
		lines = ["Honours even.","Same score. Another hand?"]
	elif tone == "distant":
		lines = [DISTANT_CLOSINGS.get(actor,[voice[1],voice[2]])[index-1]]
	else:
		var results: Array = Voices.cast.get(actor,{}).get("table",{}).get(phase,[])
		if results.size() == 2:
			if tone == "":
				lines.append_array(results)
			else:
				lines = [results[0 if tone == "friend" else 1],plain]
	if personal_table(game) and tone != "distant":
		var chosen := campaign_line(game,actor,beaten,phase,lines,false)
		if chosen != "": return chosen
	return quick_line(actor,phase,lines)

func opening(game) -> Array:
	var lines := []
	for player in game.state.players.slice(1):
		lines.append({"seat":player.seat,"actor":player.name,
			"text":phase_line(game,player.name,player.get("previously_beaten",false),"open",player.seat)})
	return lines

func closing(game) -> Array:
	var fixture_closed: bool = game.tournament_series().get("fixture_filed",false)
	if (game.is_classic() and game.state.get("result","") == "cleared" and not fixture_closed) or game.state.get("result","") == "variant_next":
		return []
	var rows: Array = game.state.get("standings",[])
	var totals: Array = game.state.get("totals",[])
	var duel: Dictionary = game.state.get("visitor_duel",{})
	if duel.get("restricted",false) and duel.get("round",1) < duel.get("deals",3): return []
	var aggregate: bool = not totals.is_empty() and ((game.is_classic() and (rows.is_empty() or fixture_closed)) or duel.has("variant") or duel.get("friendly",{}).get("deals",1) > 1)
	var scores: Array = totals if aggregate else rows.map(func(row): return row.points)
	var best: int = scores.max() if not scores.is_empty() else 0
	var tied: bool = scores.count(best) > 1
	var lines := []
	for player in game.state.players.slice(1):
		var index: int = player.get("team",player.seat)
		var theirs: int = totals[index] if aggregate else player_points(rows,index,player)
		var phase := "loss" if theirs < best else "tie" if tied else "win"
		if game.is_guest_duel() and game.state.result in ["guest_win","guest_loss","guest_draw"]:
			phase = {"guest_win":"loss","guest_loss":"win","guest_draw":"tie"}[game.state.result]
		if game.state.get("forfeited",false): phase = "win"
		# Address the best placed opponent, including when another NPC won.
		var other := 0
		var highest := -2147483648
		for opponent in game.state.players:
			var side: int = opponent.get("team",opponent.seat)
			if side == index: continue
			var points: int = totals[side] if aggregate else player_points(rows,side,opponent)
			if points > highest:
				highest = points
				other = opponent.seat
		lines.append({"seat":player.seat,"actor":player.name,
			"text":phase_line(game,player.name,player.get("previously_beaten",false),phase,player.seat,other)})
	return lines

static func player_points(rows: Array, seat: int, player: Dictionary) -> int:
	for row in rows:
		if row.seat == seat: return row.points
	return player.get("points",0)

# Monotonic timestamps belong to one process. Store only the remaining quiet plays.
func checkpoint() -> Dictionary:
	return {"spoken":spoken,"quiet_plays":maxi(0,next_play-plays),"last_seat":last_seat,
		"heard":heard.duplicate(),"addressed":addressed.duplicate()}

func resume(pace: Dictionary) -> void:
	spoken = pace.get("spoken",0)
	next_play = pace.get("quiet_plays",0)
	last_seat = pace.get("last_seat",0)
	heard = pace.get("heard",{}).duplicate()
	addressed = pace.get("addressed",{}).duplicate()

func react(players: Array, mover: Dictionary, move: Dictionary, house: Dictionary, campaign_points: int, swept: bool, now: int, game = null) -> Dictionary:
	plays += 1
	if plays < next_play or now < next_time: return {}
	if game != null and move.type in ["capture","trail"] and game.state.result.is_empty():
		var verdict := outlook_remark(game,players,now)
		if not verdict.is_empty(): return verdict
	if spoken >= MAX_PER_DEAL: return {}
	var seat: int = mover.seat
	var event := ""
	var partners: bool = house.get("partners",false) and players.size() == 4
	match move.type:
		"trail":
			if not Trail.valuable(move.card,house): return {}
			if seat == 0:
				if game == null: return {}
				seat = Trail.pickup(game,move.card)
				if seat <= 0: return {}
				event = "pickup"
			else:
				match Rules.scoring_id(move.card):
					"♦10": event = "big"
					"♠2": event = "little"
					_: event = "ace" if move.card.rank == 1 else "exposed"
		"capture":
			for item in move.items:
				var owner: int = item.get("owner", -1)
				if not item.has("cards") or owner < 0 or owner == mover.seat: continue
				if partners and owner % 2 == mover.seat % 2: continue
				if owner == 0:
					event = "steal"
					seat = mover.seat
					break
				if event.is_empty():
					event = "lost"
					seat = owner
			if event.is_empty():
				var cards := [move.card] + Rules.cards_in(move.items)
				var points := 0
				for card in cards: points += Rules.capture_points(card, house.get("scoring","classic"))
				var haul := campaign_points >= 250 or points >= 3 or cards.size() >= 6 or swept
				if haul or move.items.size() >= 3:
					event = "haul" if haul else "good"
					seat = 0
					for i in range(players.size() - 1):
						var witness := 1 + (last_seat + i) % (players.size() - 1)
						if witness != mover.seat and (not partners or witness % 2 != mover.seat % 2) and not heard.has([witness,event]):
							seat = witness
							break
				if seat == 0 and swept and mover.seat > 0:
					seat = mover.seat
					event = "sweep"
	if seat <= 0 or heard.has([seat,event]): return {}
	if event.is_empty():
		if game == null or plays < 8 or heard.has("between_plays"): return {}
		var aside := between_plays(players,seat,game)
		if aside.is_empty(): return {}
		heard["between_plays"] = true
		pace(seat,now)
		return aside
	var actor: String = players[seat].name
	var lines: Array = Voices.cast.get(actor,{}).get("table",{}).get(event,[])
	if lines.is_empty(): return {}
	var other: int = mover.seat if mover.seat != seat else 0
	# A trail is the speaker’s own predicament, irrespective of their friendships.
	var tone := ""
	if game != null and game.is_classic() and not game.state.get("practice",false):
		tone = custom_relationship(game,seat,other)
	elif game != null and campaign_seats(game) and other == 0:
		tone = relationship(game,actor,players[seat].get("previously_beaten",false))
	if tone == "distant": return {}
	if event in ["good","haul","lost"] and lines.size() >= 2 and tone != "":
		lines = [lines[0 if tone == "friend" else 1]]
	if event == "lost" and game != null and game.is_classic() and relationship_lines.has(actor):
		match tone:
			"friend","rival":
				var build_lines: Array = relationship_lines[actor][tone]
				lines = lines + [build_lines[0]] + build_lines.slice(2)
			"wary": lines = lines + [relationship_lines[actor].wary]
	var line: String
	if game != null and personal_table(game):
		var personal: bool = (event == "lost" and mover.seat == 0) or event == "steal"
		line = campaign_line(game, actor, players[seat].get("previously_beaten",false), event, lines, personal)
	else:
		if event == "steal" and tone in ["friend","rival"] and relationship_lines.has(actor):
			lines = [relationship_lines[actor][tone][1]]
		line = match_line(game,actor,event,lines)
	if line.is_empty(): return {}
	heard[[seat,event]] = true
	pace(seat,now)
	var response := {"actor":actor,"seat":seat,"text":line}
	if event == "lost" and mover.seat > 0:
		var replies: Array = Voices.cast.get(mover.name,{}).get("table",{}).get("steal",[])
		if game != null and game.is_classic() and tone in ["friend","rival"] and relationship_lines.has(mover.name):
			replies = [relationship_lines[mover.name][tone][1]]
		if not replies.is_empty():
			var reply := match_line(game,mover.name,"peer_capture",replies)
			if reply != "": response.reply = {"actor":mover.name,"seat":mover.seat,"text":reply}
	return response

func outlook_remark(game, players: Array, now: int) -> Dictionary:
	var verdicts := Outlook.events(game)
	if verdicts.is_empty(): return {}
	var announced: Dictionary = game.state.get("table_outlook_spoken",{})
	for offset in range(players.size()-1):
		var seat := 1 + (last_seat + offset) % (players.size()-1)
		var side: String = str(players[seat].get("team",seat))
		if announced.has(side): continue
		var event: String = verdicts.get(seat,"")
		if event.is_empty(): continue
		var actor: String = players[seat].name
		var lines: Array = Voices.cast.get(actor,{}).get("table",{}).get(event,[])
		if lines.is_empty(): continue
		announced[side] = event
		game.state.table_outlook_spoken = announced
		pace(seat,now)
		return {"actor":actor,"seat":seat,"text":quick_line(actor,event,lines)}
	return {}

# A one-line reaction may sit out the next deal instead of repeating verbatim.
static func match_line(game, actor: String, event: String, lines: Array) -> String:
	if game == null or not game.is_classic(): return quick_line(actor,event,lines)
	var histories: Dictionary = game.state.get_or_add("table_recent_lines",{})
	var recent: Array = histories.get_or_add(actor,[])
	var eligible := lines.filter(func(line): return line not in recent.slice(-2))
	if eligible.is_empty(): return ""
	var line := quick_line(actor,event,eligible)
	recent.append(line)
	if recent.size() > 2: recent.pop_front()
	return line

func pace(seat: int, now: int) -> void:
	last_seat = seat
	spoken += 1
	next_play = plays + 4
	next_time = now + DISPLAY_MS + 1200

func between_plays(players: Array, seat: int, game) -> Dictionary:
	var actor: String = players[seat].name
	if not banter.has(actor) or (personal_table(game) and relationship(game,actor,false) == "distant"): return {}
	if players.size() == 2:
		var lines := ["Do you count out loud at home?","Have you left me a card worth taking?","What would you have trailed there?"]
		return {"actor":actor,"seat":seat,"text":quick_line(actor,"between",lines)}
	var peer := 1 + seat % (players.size()-1)
	var who: String = players[peer].name
	var lines := [
		["%s, are we keeping our own count?", "Until somebody asks for my pencil."],
		["%s, do you still play on Sundays?", "Only if they let me cut the pack."],
		["%s, did you hear the wireless score?", "Half the bar counted it differently."]
	]
	if game.is_classic():
		match custom_relationship(game,seat,peer):
			"friend": lines = [["%s, cards easy to see?", "Yes, thanks for asking."],["%s, enough elbow room?", "Plenty. Make yourself comfortable."]]
			"wary": lines = [["%s, both keeping score?", "I’ve got my own pencil."],["%s, mind moving your pile?", "There. You can see mine now."]]
			"rival": lines = [["%s, keeping up?", "Count your own pile."],["%s, getting nervous?", "Ask me when we count."],["%s, enjoying the game?", "I will when I beat you."]]
	var questions := lines.map(func(pair): return pair[0])
	var question := quick_line(actor,"peer",questions)
	var pair: Array = lines[questions.find(question)]
	return {"actor":actor,"seat":seat,"text":question % Voices.display_name(who).get_slice(" ",0),
		"reply":{"actor":who,"seat":peer,"text":pair[1]}}

func campaign_line(game, actor: String, beaten: bool, event: String, ordinary: Array, personal: bool) -> String:
	var tone := relationship(game,actor,beaten)
	if tone == "distant" and personal: return ""
	var histories: Dictionary = game.apartment().get_or_add("table_remarks",{})
	var recent: Array = histories.get_or_add(actor,[])
	var candidates: Array = ordinary.duplicate()
	var asides := []
	if personal and tone != "" and not addressed.has(actor):
		if tone == "wary" and event == "lost":
			asides.append(relationship_lines[actor].wary)
		elif tone in ["friend","rival"]:
			# The speaker gives ground, takes the upper hand, or addresses the player either way.
			var replies: Array = relationship_lines[actor][tone]
			asides.append(replies[1] if event in ["steal","sweep"] else replies[0])
			if event == "lost": asides.append_array(replies.slice(2))
		candidates = asides + candidates
	# Prefer unheard remarks. Once the pool is exhausted, use the oldest fit.
	# A tiny event pool can fall silent rather than echoing the last two lines.
	var choice := ""
	var oldest := maxi(0,recent.size()-2)
	for text: String in candidates:
		var age := recent.find(text)
		if age == -1:
			choice = text
			break
		if age < oldest:
			oldest = age
			choice = text
	if choice != "":
		if choice in asides: addressed[actor] = true
		recent.erase(choice)
		recent.append(choice)
		if recent.size() > RECENT_LINES: recent.pop_front()
	return choice

static func quick_line(actor: String, event: String, lines: Array) -> String:
	var key := actor + "/" + event
	var index := 0
	if lines.size() > 1:
		if last_variant.has(key):
			index = (int(last_variant[key]) + voice_rng.randi_range(1, lines.size() - 1)) % lines.size()
		else:
			index = voice_rng.randi_range(0, lines.size() - 1)
		last_variant[key] = index
	return lines[index]
