extends RefCounted

const DATA = preload("res://scripts/backstories.gd")
const RULES = preload("res://scripts/rules.gd")
const CONDITIONS = {
	"sweep": "on a sweep", "haul": "taking at least four table cards", "face": "playing a court card",
	"near": "leaving at most one table item", "own_build": "taking your own build",
	"rival_build": "stealing a rival build", "many_spades": "capturing at least three spades",
	"suit_switch": "changing suit from your previous capture", "special": "taking a Cassino",
	"exact_one": "taking exactly one table card", "build": "taking any build", "long_streak": "at streak four or higher",
	"first": "on your first capture", "three_suits": "capturing exactly three suits",
	"rank_switch": "switching numeral ranks", "streak": "at streak three or higher", "after_trail": "capturing after you trail",
	"live_drink": "with a drink active", "final_hand": "with no cards left in stock", "four_suits": "capturing all four suits",
	"exact_sweep": "clearing a single table item", "large_build": "taking a build of three or more cards",
	"match": "matching a loose card’s rank", "after_rival_trail": "after a rival trails",
	"small_special": "taking a Cassino with at most three cards in the capture", "relay": "alternating courts and numerals",
	"low": "taking an ace and a two together", "three_table": "taking exactly three table cards",
	"small_haul": "taking exactly two table cards", "wallet": "with at least 25 credits",
	"after_build": "capturing after you build", "opening": "in your first four captures",
	"last_card": "on your last card of the deal", "printed": "capturing a changed card",
}

var entries: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/personas.json"))

static func account(profile: Dictionary) -> Dictionary:
	return profile.get_or_add("personas", {"keepsakes": {}, "unlocked": {}, "runs": {}})

func percent(profile: Dictionary, journal: DATA, id: String) -> int:
	return (journal.heard(profile, id).size() + int(account(profile).keepsakes.has(id))) * 20

func discover(profile: Dictionary, id: String, keepsake: String) -> void:
	if entries.has(id):
		account(profile).keepsakes[id] = keepsake

func note_item(profile: Dictionary, id: String, label: String) -> void:
	if not entries.has(id) or label.is_empty():
		return
	var notes: Dictionary = account(profile).get_or_add("items", {})
	var known: Array = notes.get_or_add(id, [])
	if not known.has(label):
		known.append(label)

func eligible(profile: Dictionary, id: String) -> bool:
	return id.is_empty() or account(profile).unlocked.has(id)

func describe(id: String) -> String:
	var ability: Dictionary = entries[id]
	return "%s · +%d base %s." % [ability.trait, ability.bonus, CONDITIONS[ability.condition]]

func bonus(id: String, ctx: Dictionary, live_drink: bool, previous_rank: int) -> int:
	if id.is_empty() or not entries.has(id):
		return 0
	var ability: Dictionary = entries[id]
	var applies := false
	match ability.condition:
		"sweep": applies = ctx.sweep
		"haul": applies = ctx.cards.size() >= 5
		"face": applies = ctx.played.rank > 10
		"near": applies = ctx.remaining <= 1
		"own_build": applies = ctx.own_build
		"rival_build": applies = ctx.rival_build
		"many_spades": applies = ctx.cards.filter(func(card): return card.suit == "♠").size() >= 3
		"suit_switch": applies = not ctx.previous_suit.is_empty() and ctx.previous_suit != ctx.played.suit
		"special": applies = ctx.cassino
		"exact_one": applies = ctx.cards.size() == 2
		"build": applies = ctx.builds > 0
		"long_streak": applies = ctx.streak >= 4
		"first": applies = ctx.captures == 1
		"three_suits": applies = ctx.suits == 3
		"rank_switch": applies = previous_rank in range(1, 11) and ctx.played.rank <= 10 and previous_rank != ctx.played.rank
		"streak": applies = ctx.streak >= 3
		"after_trail": applies = ctx.previous_move == "trail"
		"live_drink": applies = live_drink
		"final_hand": applies = ctx.stock == 0
		"four_suits": applies = ctx.suits == 4
		"exact_sweep": applies = ctx.sweep and ctx.items.size() == 1
		"large_build": applies = ctx.items.any(func(item): return item.has("cards") and item.cards.size() >= 3)
		"match": applies = ctx.items.any(func(item): return not item.has("cards") and item.rank == ctx.played.rank)
		"after_rival_trail": applies = ctx.last_rival == "trail"
		"small_special": applies = ctx.cassino and ctx.cards.size() <= 3
		"relay": applies = ctx.relay
		"low": applies = ctx.pair
		"three_table": applies = ctx.cards.size() == 4
		"small_haul": applies = ctx.cards.size() == 3
		"wallet": applies = ctx.wallet >= 25
		"after_build": applies = ctx.previous_move == "build"
		"opening": applies = ctx.captures <= 4
		"last_card": applies = ctx.stock == 0 and ctx.held.is_empty()
		"printed": applies = ctx.cards.any(func(card): return card.has("variant"))
	return ability.bonus if applies else 0

func cleared_colors(profile: Dictionary, id: String) -> int:
	var colors: Dictionary
	if id == profile.get("persona", ""):
		colors = profile.colors
	else:
		colors = account(profile).runs.get(id, {}).get("colors", {})
	return colors.keys().filter(func(key): return key != "secret" and colors[key].get("cleared",0) >= 12).size()

func completion(profile: Dictionary, journal: DATA, collected: int, catalogue_size: int, colours: int) -> Dictionary:
	var finished := 0
	var points := collected + cleared_colors(profile, "")
	for actor in entries:
		var clears := cleared_colors(profile, actor)
		finished += int(clears == colours)
		points += floori(percent(profile, journal, actor) / 20.0) + clears
	var total := catalogue_size + colours + entries.size() * (5 + colours)
	return {"campaigns": finished, "percent": floori(100.0 * points / total)}
