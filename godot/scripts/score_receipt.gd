extends RefCounted

const Rules = preload("res://scripts/rules.gd")
const Burst = preload("res://scripts/score_burst.gd")
const GOLD = Color("#f4b977")

static func from_move(move: Dictionary, combo: Dictionary, actor: String, swept: bool, scoring: String) -> Dictionary:
	var cards := [move.card] + Rules.cards_in(move.items)
	var marks: Array[String] = []
	var chain: Array[Dictionary] = []
	var intensity := 0
	if move.type == "capture":
		var diamond := scoring == "diamond"
		var builds := 0
		var built_cards := 0
		var reveal: Array[Dictionary] = []
		var awarded: bool = move.get("awarded", false)
		for item in move.items:
			var in_build: bool = item.has("cards")
			var contents := Rules.cards_in([item])
			if in_build:
				builds += 1
				built_cards += contents.size()
			for index in contents.size():
				reveal.append({"card": contents[index], "taken": true, "build_size": contents.size() if in_build and index == contents.size() - 1 else 0})
		reveal.append({"card": move.card, "taken": awarded, "build_size": 0})
		var taken := cards.size() - (0 if awarded else 1)
		if taken > 0:
			var take := "%d CARD%s" % [taken, "S" if taken > 1 else ""]
			if built_cards > 0:
				take += " · %d FROM BUILDS" % built_cards
			marks.append(take)
		var strength := maxi(0, taken - 1) + built_cards
		var accents: Array[Color] = []
		var prizes := {"♦7": "DIAMOND SEVEN"} if diamond else {"♦10": "BIG CASSINO", "♠2": "LITTLE CASSINO"}
		var ranks := {}
		for beat in reveal:
			var card: Dictionary = beat.card
			var face := Rules.scoring_id(card)
			ranks[card.rank] = ranks.get(card.rank, 0) + 1
			var kind := "spade" if card.suit == "♠" and not diamond else ""
			if card.rank == 1:
				kind = "ace"
			if scoring == "spade" and face == "♠11":
				kind = "spade_jack"
				marks.append("JACK OF SPADES")
				strength += 3
			if prizes.has(face):
				kind = "big" if face == "♦10" else "little" if face == "♠2" else "diamond"
				if not marks.has(prizes[face]):
					marks.append(prizes[face])
				strength += 5 if kind == "big" else 4
			beat.style = Burst.CARD_BURSTS.get(kind, Burst.CARD_BURSTS["plain"])
			chain.append(beat)
		var sets: Array[String] = []
		for rank in ranks:
			if ranks[rank] >= 4:
				sets.append("%d × %s" % [ranks[rank], Rules.RANKS[rank]])
		var finale := ""
		if not sets.is_empty():
			finale = "FOUR OF A KIND" if sets.size() == 1 and sets[0].begins_with("4") else "MATCHING SETS"
			marks.append("  /  ".join(sets))
			strength += sets.size() * 8
		if builds >= 2 or built_cards >= 5:
			var build_mark := "%d BUILDS TAKEN" % builds if builds >= 2 else "MASSIVE BUILD TAKEN"
			if finale.is_empty():
				finale = build_mark
			else:
				marks.append(build_mark)
			strength += built_cards
		var spades := cards.filter(func(card): return card.suit == "♠").size()
		if spades > 0 and not diamond:
			marks.append("%d SPADE%s" % [spades, "" if spades == 1 else "S"])
			accents.append(Color("#a7c5fa"))
			strength += spades
		var aces := cards.filter(func(card): return card.rank == 1).size()
		if aces > 0:
			marks.append("%d ACE%s" % [aces, "" if aces == 1 else "S"])
			accents.append(Color("#80edd5"))
			strength += aces * 2
		if swept:
			marks.append("SWEEP")
			accents.append(GOLD)
			strength += 6
		var tide_points := int(combo.get("tide_points",0))
		if tide_points:
			marks.append("TURNING TIDE +%d" % tide_points)
			accents.append(Collectibles.COLOURS[Collectibles.MYTHIC])
			if finale.is_empty(): finale = "TURNING TIDE"
		intensity = mini(4, ceili(strength / 3.0))
		if not marks.is_empty():
			combo = combo.duplicate()
			if not awarded:
				var entries: Array[Dictionary] = []
				var merit := Burst.Meter.value(cards,move.items,swept,scoring,combo.get("subtotal",0),entries,combo)
				if combo.has("capture_award"):
					apportion(entries,merit,combo.capture_award)
					entries.append_array(combo.preparation_sources)
					merit = combo.points
				combo.meter_entries = entries
				combo.meter_value = merit
				combo.meter_laps = Burst.Meter.laps_for(merit)
			combo.merge({"take_strength": strength, "accents": accents, "swept": swept, "finale": finale,
				"rank_sets": sets.size(), "large_builds": builds if builds >= 2 or built_cards >= 5 else 0})
	if combo.is_empty() and marks.is_empty():
		return {}
	var result := combo.duplicate()
	result.marks = "  ·  ".join(marks)
	result.chain = chain
	result.actor = actor
	result.intensity = intensity
	result.play_type = move.type
	return result

# Allocate the settled capture to its card beats, then display the separately
# settled preparation awards. Cumulative rounding keeps the final bank exact.
static func apportion(entries: Array[Dictionary], total: int, award: int) -> void:
	if total == award or total <= 0: return
	var original := 0
	var credited := 0
	for entry: Dictionary in entries:
		original += int(entry.amount)
		var cumulative := roundi(float(original) * award / total)
		entry.amount = cumulative - credited
		credited = cumulative
