class_name RivalMemory
extends RefCounted

static func memory(collection: Dictionary, rival: String) -> Dictionary:
	var record: Dictionary = collection.rivals.get_or_add(rival, {"affinity": 0, "noticed": 0,
		"builds": 0, "sweeps": 0, "prints": {}, "visits": {}})
	record.merge({"results": {}, "last_choice": ""})
	return record

static func change(collection: Dictionary, rival: String, amount: int) -> void:
	var record := memory(collection, rival)
	record.affinity = clampi(record.affinity + amount, -6, 6)

static func finish_table(collection: Dictionary, name: String, venue: String, won: bool) -> void:
	var record := memory(collection, name)
	var result: Dictionary = record.results.get_or_add(venue, {"won": 0, "lost": 0})
	var key := "won" if won else "lost"
	result[key] += 1

static func rematch(collection: Dictionary, player: Dictionary, venue: String) -> Dictionary:
	var record := memory(collection, player.name)
	var seen_here: Dictionary = record.results.get(venue, {})
	var retry: bool = seen_here.get("lost", 0) > 0
	var elsewhere: bool = record.visits.keys().any(func(place): return place != venue)
	if not retry and (not elsewhere or record.noticed < 4):
		return {}
	var trust: int = record.affinity
	var stance := "Friendly Return" if trust >= 2 else "Grudge Match" if trust <= -2 else "Settling the Score"
	var task := "own_build" if record.builds >= 2 else "sweep" if record.sweeps >= 2 else "haul"
	if trust >= 2:
		task = "tip"
	var event := {"id": "rematch-" + player.name, "speaker": player.name, "title": stance,
		"type": task, "status": "pending", "rematch": true, "retry": retry, "stake": 6 if trust <= -2 else 0}
	event.text = rematch_offer(event)
	return event

static func rematch_offer(event: Dictionary) -> String:
	if event.type == "tip": return "Care for a read of this deal? I can tell you what I’d watch for."
	if event.get("stake",0) > 0: return "Six credits says you can’t pull off the challenge in this deal."
	return "Care to try a challenge on this deal?"

static func event_recap(outcome: String, speaker: String) -> String:
	# Existing saves may contain a relationship label appended to the result.
	for label in ["Trusts you","Friendly","Resents you","Wary","Neutral"]:
		var suffix := " %s · %s." % [speaker,label]
		if outcome.ends_with(suffix): return outcome.trim_suffix(suffix)
	return outcome

static func observe(collection: Dictionary, opponents: Array, move: Dictionary, venue: String) -> void:
	for player in opponents:
		var record := memory(collection, player.name)
		record.noticed = mini(80, record.noticed + 1)
		record.visits[venue] = true
		if move.type == "build":
			record.builds = mini(12, record.builds + 1)
		if move.type == "capture" and move.remaining.is_empty():
			record.sweeps = mini(12, record.sweeps + 1)
		# Only the card being played and the table cards are public.
		for card in [move.card] + CassinoRules.cards_in(move.items):
			if card.has("variant"):
				record.prints[card.id] = true

# Only loose cards actually trailed in public have an identifiable owner.
static func remember_exchange(game, seat: Dictionary, move: Dictionary) -> void:
	var trails: Dictionary = game.state.get_or_add("public_trails",{})
	if move.type=="trail":
		trails[move.card.id]={"seat":seat.seat,"name":seat.name}
		return
	for item in move.items:
		var previous: Dictionary = trails.get(item.id,{})
		trails.erase(item.id)
		if move.type!="capture" or previous.is_empty() or previous.seat==seat.seat or (previous.seat!=0 and seat.seat!=0): continue
		var rival_name: String=previous.name if seat.seat==0 else seat.name
		var record := memory(game.progress(game.state.color),rival_name)
		var weight := 1 + 3*CassinoRules.special(item) + int(move.remaining.is_empty())
		if weight<=int(record.get("remembered_hand",{}).get("weight",0)): continue
		# Keep the face, the played card and the actual capture, never either hand.
		record.remembered_hand={"rival":rival_name,"face":item.duplicate(true),"card":move.card.duplicate(true),
			"taken":move.items.duplicate(true),"house":game.state.get("house",{}).duplicate(),"venue":game.venue().name,"human_took":seat.seat==0,"weight":weight}

static func recollection(hand: Dictionary) -> String:
	var face := CassinoRules.spoken_label(hand.face)
	var played := CassinoRules.label(hand.card)
	var account := ("At %s I trailed %s. You took it with %s." if hand.human_took else "Remember %s? You trailed %s. I took it with %s.") % [hand.venue,face,played]
	match hand.get("rival",""):
		"Nell": return account + " I could have done with five minutes of peace. They were still counting it on the last bus."
		"Kit": return account + " One of my apprentices chalked the hand on my workbench. I’ve been planing round it."
		"Rook": return account + " You should have heard the intake of breath. I used to stand in the wings for a sound like that."
		"Mara": return account + " My mother dealt it out for me over the soup pot. Apparently I ought to hear her side of it."
		"Ellis": return account + " I set it out again at home. Funny how much you can change by moving one card."
	return account + (" I’ll hang on to that rank a little longer tonight." if hand.human_took else " I kept the score slip.")

static func practice_trail(hand: Dictionary) -> Dictionary:
	# Supply a hypothetical card. The rival only remembers what was face up.
	var rest: Array=hand.taken.filter(func(c): return c.id!=hand.face.id)
	var used: Array=CassinoRules.cards_in(hand.taken).map(func(c): return c.id)
	used.append(hand.card.id)
	for rank in range(1,11 if hand.get("house",{}).get("short_deck",false) else 14):
		for suit in CassinoRules.SUITS:
			var other := {"id":suit+str(rank),"rank":rank,"suit":suit}
			if other.id not in used and not CassinoRules.capture(hand.card,rest+[other],hand.get("house",{})): return other
	return {}

static func pressure(player: Dictionary, move: Dictionary, cards: Array) -> float:
	var record: Dictionary = player.get("memory", {})
	if record.is_empty():
		return 0.0
	var affinity: int = record.affinity
	var hostile: float = clampf(-affinity * .45, 0.0, 2.7)
	var friendly: float = clampf(affinity * .30, 0.0, 1.8)
	var familiarity: float = minf(.9, record.noticed * .035)
	var familiar_build: float = minf(1.6, record.builds * .23)
	var watched_cards: int = cards.filter(func(card): return record.prints.has(card.id)).size()
	var human_build: bool = move.items.any(func(item): return item.get("owner", -1) == 0)
	match move.type:
		"capture":
			return watched_cards * (familiarity + hostile - friendly * .50) \
				+ (familiar_build + 2.1 * hostile - 2.6 * friendly if human_build else 0.0)
		"build":
			return friendly * .78
		"trail":
			return -hostile if record.sweeps >= 2 else 0.0
	return 0.0
