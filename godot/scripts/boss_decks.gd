class_name BossDecks
extends RefCounted

const Rules = preload("res://scripts/rules.gd")
const SEATS = {
	"cellar": 1, "boiler": 2, "billiards": 3, "lock-in": 1,
	"speakeasy": 2, "jazz": 3, "carriage": 1, "salon": 1,
	"casino": 3, "penthouse": 1, "vault": 2, "host": 1,
}
const COLORS = {
	"red": ["Copper", "a capture of at least two table cards"],
	"orange": ["Amber", "a haul of at least three table cards"],
	"yellow": ["Marigold", "a sweep"],
	"green": ["Jade", "a two-capture streak"],
	"blue": ["Cobalt", "taking a build"],
	"indigo": ["Midnight", "switching between face and numeral captures"],
	"violet": ["Amethyst", "taking an ace or two"],
	"black": ["Onyx", "taking a Cassino"],
	"white": ["Ivory", "taking three different suits"],
	"secret": ["Unmarked", "sweeping or taking a build"],
	"standard": ["Printer’s", "taking one loose matching rank"],
}
const LANDING_PRESSURE := 12
const KITS = {
	"last-call": {
		"title": "Closing Inventory", "plan": "Clears the table or leaves a single card.",
		"cards": [["Brass Latch", "empty", 15], ["Last Glass", "one", 10],
			["Coat Check", "pair", 8], ["Bar Rag", "empty", 12], ["Patron's Tab", "color", 18],
			["Closing Bell", "color", 13]],
		"prize": ["Closing Key", "crown", "×1.45 when your capture leaves at most one table item. +6 base if exactly two remain."],
	},
	"change-of-suit": {
		"title": "Four Steps", "plan": "Alternates suits and cuts in to steal builds.",
		"cards": [["Foxglove Step", "switch", 12], ["Borrowed Heel", "steal", 16],
			["Silk Turn", "switch", 15], ["Guest Lead", "court", 9], ["Room for Two", "color", 18],
			["Second Measure", "color", 13]],
		"prize": ["Silk Step", "chameleon", "×1.45 when your capturing suit differs from your last capture."],
	},
	"hold-the-line": {
		"title": "House Sequence", "plan": "Maintains capture streaks and protects the house's scoring cards.",
		"cards": [["Black Appointment", "chain", 13], ["Private Ledger", "chain", 17],
			["Velvet Claim", "special", 14], ["House Counter", "pair", 8], ["Final Place", "color", 20],
			["Host's Signature", "color", 15]],
		"prize": ["House Signature", "sequence", "×1.55 starting on your third consecutive capture. +6 base on the second."],
	},
	"cellar-title": {
		"title": "Short Order", "contract": "one",
		"plan": "Plays for leaving at most one table item.",
		"cards": [["Short Order", "one", 12], ["Clean Counter", "one", 15],
			["Copper Ladle", "pair", 8], ["Second Sitting", "chain", 10],
			["Bread Ticket", "color", 16], ["Supper Chit", "color", 13]],
		"prize": ["Copper Ladle", "closeout", "+24 base when sweeping a single item. Otherwise +6 base for taking one item."],
	},
	"boiler-title": {
		"title": "Steam Gauge", "contract": "pair",
		"plan": "Plays for taking two or more table cards.",
		"cards": [["Steam Gauge", "pair", 12], ["Pressure Gauge", "pair", 15],
			["Pressure Dial", "pair", 8], ["Bleed Valve", "chain", 10],
			["Shift Whistle", "color", 16], ["Blank Time Sheet", "color", 13]],
		"prize": ["Pressure Dial", "cargo", "×1.12 for each table card you take beyond the first. On a single-card take, +6 base if the capture includes a spade."],
	},
	"billiards-title": {
		"title": "Clean Break", "contract": "empty",
		"plan": "Plays for sweeping the table.",
		"cards": [["Clean Break", "empty", 12], ["Chalk Line", "empty", 15],
			["Ivory Marker", "pair", 8], ["Corner Pocket", "chain", 10],
			["Baize Brush", "color", 16], ["Marker’s Sleeve", "color", 13]],
		"prize": ["Ivory Marker", "broom", "×1.55 if this capture sweeps. Otherwise +6 base when at most two items remain."],
	},
	"speakeasy-title": {
		"title": "Cross Pollination", "contract": "switch",
		"plan": "Plays for changing suit from your last capture.",
		"cards": [["Cross Pollination", "switch", 12], ["Flower Ledger", "switch", 15],
			["Pressed Violet", "pair", 8], ["Black Ribbon", "chain", 10],
			["Funeral Spray", "color", 16], ["Order Book", "color", 13]],
		"prize": ["Pressed Violet", "facets", "+9 base per different suit in the capture."],
	},
	"jazz-title": {
		"title": "Second Chorus", "contract": "chain",
		"plan": "Plays for making consecutive captures.",
		"cards": [["Second Chorus", "chain", 12], ["Encore Slip", "chain", 15],
			["Brass Downbeat", "pair", 8], ["Second Set", "chain", 10],
			["Muted Cornet", "color", 16], ["Running Order", "color", 13]],
		"prize": ["Brass Downbeat", "cadence", "+0.16 multiplier per earlier capture in the streak, up to +0.80."],
	},
	"carriage-title": {
		"title": "Return Ticket", "contract": "steal",
		"plan": "Plays for taking a rival’s build.",
		"cards": [["Return Ticket", "steal", 12], ["Return Stub", "steal", 15],
			["Return Punch", "pair", 8], ["Last Connection", "chain", 10],
			["Cancelled Service", "color", 16], ["Lost Property", "color", 13]],
		"prize": ["Return Punch", "salvage", "×1.8 when you steal a rival's build. Otherwise +6 base after a rival trails."],
	},
	"casino-title": {
		"title": "Court Courtesy", "contract": "court",
		"plan": "Plays for capturing with a court card.",
		"cards": [["Court Courtesy", "court", 12], ["House Counter", "court", 15],
			["Velvet Counter", "pair", 8], ["Chip Rack", "chain", 10],
			["Cash Window", "color", 16], ["Pension Slip", "color", 13]],
		"prize": ["Velvet Counter", "freight", "+22 base when taken from the table."],
	},
	"penthouse-title": {
		"title": "Private Lift", "contract": "own",
		"plan": "Plays for taking your own build.",
		"cards": [["Private Lift", "own", 12], ["Landing Bell", "own", 15],
			["Lift Key", "pair", 8], ["Third Landing", "chain", 10],
			["Service Bell", "color", 16], ["Overtime Sheet", "color", 13]],
		"prize": ["Lift Key", "scaffold", "+20 base per build in this capture. Without a build, +6 base for taking a matching rank."],
	},
	"vault-title": {
		"title": "Double Entry", "contract": "special",
		"plan": "Plays for capturing Big or Little Cassino.",
		"cards": [["Double Entry", "special", 12], ["Deposit Slip", "special", 15],
			["Folio Seal", "pair", 8], ["Missing Leaf", "chain", 10],
			["Call Slip", "color", 16], ["Reading Room", "color", 13]],
		"prize": ["Folio Seal", "jackpot", "×1.65 when taking Big or Little Cassino."],
	},
	"scarlet-ring-title": {
		"title": "Clean Count", "contract": "straight",
		"plan": "Takes a single loose card matching the played rank.",
		"cards": [["Corner Bell", "straight", 12], ["First Count", "straight", 15],
			["Paid Purse", "one", 9], ["Second’s Slip", "switch", 12],
			["Ring Tally", "color", 17], ["Last Round", "color", 14]],
		"prize": ["Corner Bell", "caliper", "×1.35 when taking one loose matching rank."],
	},
}
const RULES = {
	"empty": "sweeping", "one": "leaving at most one item", "pair": "taking at least two table cards",
	"switch": "playing a different suit than the previous capture", "steal": "taking an opponent’s build",
	"court": "capturing with a face card", "chain": "making the second or later capture in a streak",
	"own": "taking your own build", "special": "taking Big or Little Cassino",
	"straight": "taking one loose matching rank",
}

static func boss_prints(boss_id: String, color: String, chapter: int) -> Dictionary:
	var position := COLORS.keys().find(color)
	var specs: Array = KITS[boss_id].cards
	var accent: Array = COLORS[color]
	var result := {}
	for i in range(specs.size()):
		var slot := (position * 11 + chapter * 19 + i * 17) % 52
		@warning_ignore("integer_division")
		var suit: String = Rules.SUITS[slot / 13]
		var spec: Array = specs[i]
		var rule: String = RULES.get(spec[1], accent[1])
		result[suit + str(slot % 13 + 1)] = {"name": accent[0] + " " + spec[0], "rule": spec[1],
			"pressure": spec[2], "text": "+%d pressure for the boss on %s." % [spec[2], rule]}
	return result

static func add_prizes(deck: Dictionary) -> void:
	var accent: String = COLORS[deck.id][0]
	for i in range(KITS.size()):
		var boss_id: String = KITS.keys()[i]
		var prize: Array = KITS[boss_id].prize
		var slots := boss_prints(boss_id, deck.id, i).keys()
		var district := i if i < 3 else floori((i - 3) / 3.0)
		var base := 38 + 7 * district
		var slot: String = slots[0]
		var id := slot + "/boss-" + boss_id
		deck.variants[id] = {"id": id, "slot": slot, "name": accent + " " + prize[0],
			"base": base, "factor": 1.0, "risk": false, "seal": null, "family": prize[1],
			"text": "+%d base when captured. %s" % [base, prize[2]]}
		if not deck.has("boss_prizes"):
			deck.boss_prizes = {}
		deck.boss_prizes[boss_id] = id

static func call_landing(player: Dictionary, table: Array) -> void:
	player.erase("landing")
	if table.any(func(item): return item.get("lift_owner",-1) == player.seat): return
	for item in table:
		if item.has("cards"): continue
		for card in player.hand:
			for move in Rules.moves(table,player,card,[item]):
				if move.type != "build": continue
				player.landing = {"item":item.id,"rank":move.build.rank}
				return

static func announced_build(player: Dictionary, move: Dictionary) -> bool:
	if move.type != "build" or not player.has("landing"): return false
	return move.build.rank == player.landing.rank and move.items.any(func(item): return item.get("id","") == player.landing.item)

static func score(player: Dictionary, move: Dictionary, cards: Array) -> int:
	if not player.has("boss_color") or move.type != "capture":
		return 0
	var total := LANDING_PRESSURE if move.items.any(func(item): return item.get("lift_owner",-1) == player.seat) else 0
	for card in cards:
		var print_data: Dictionary = card.get("boss_print", {})
		if not print_data.is_empty() and qualifies(print_data.rule, player, move, cards):
			total += int(print_data.pressure)
	return total

static func preference(player: Dictionary, move: Dictionary, cards: Array) -> float:
	if not player.has("boss_color"):
		return 0.0
	if move.type == "capture":
		var active := score(player, move, cards)
		return active * .27 + (4.0 if signature(player,move,cards) else 0.0)
	if move.type == "build":
		if player.boss_id == "penthouse-title": return 15.0 if announced_build(player,move) else 4.0
		if player.boss_id == "change-of-suit": return 2.0
	return -1.0 if player.boss_id == "hold-the-line" and player.get("boss_streak", 0) > 0 else 0.0

static func signature(player: Dictionary, move: Dictionary, cards: Array) -> bool:
	if move.type != "capture": return false
	match player.boss_id:
		"last-call": return move.remaining.size() <= 1
		"change-of-suit": return qualifies("switch",player,move,cards) or qualifies("steal",player,move,cards)
		"hold-the-line": return player.get("boss_streak",0) >= 2 or qualifies("special",player,move,cards)
	return qualifies(KITS[player.boss_id].contract,player,move,cards)

static func qualifies(rule: String, player: Dictionary, move: Dictionary, cards: Array) -> bool:
	var before: int = player.get("boss_rank", 0)
	var suit: String = player.get("boss_suit", "")
	var streak: int = player.get("boss_streak", 0) + 1
	var build: bool = move.items.any(func(item): return item.has("cards"))
	var special: bool = cards.any(func(card): return CassinoRules.scoring_id(card) in ["♦10", "♠2"])
	match rule:
		"straight": return Rules.straight_match(move)
		"empty": return move.remaining.is_empty()
		"one": return move.remaining.size() <= 1
		"pair": return cards.size() >= 3
		"switch": return not suit.is_empty() and suit != move.card.suit
		"steal": return move.items.any(func(item): return item.has("cards") and item.owner != player.seat)
		"court": return move.card.rank > 10
		"chain": return streak >= 2
		"own": return move.items.any(func(item): return item.has("cards") and item.owner == player.seat)
		"special": return special
	match player.boss_color:
		"standard": return Rules.straight_match(move)
		"orange": return cards.size() >= 4
		"yellow": return move.remaining.is_empty()
		"green": return streak >= 2
		"blue": return build
		"indigo": return before > 0 and (before > 10) != (move.card.rank > 10)
		"violet": return cards.any(func(card): return card.rank <= 2)
		"black": return special
		"white": return cards.map(func(card): return card.suit).reduce(
			func(suits: Dictionary, current) -> Dictionary:
				suits[current] = true
				return suits, {}).size() >= 3
		"secret": return build or move.remaining.is_empty()
	return cards.size() >= 3
