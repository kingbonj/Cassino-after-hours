extends RefCounted

# A served house order counts until it runs out. The deck can stay unmodified.
static var SETS: Array = preload("res://data/ladder.json").data.preparation_sets

const BASE := 8
const FIRST := 12

static func pieces(line: Dictionary, deck: String, outfit: int, keepsake: String, order: String) -> int:
	var matching_outfit: bool = line.outfits.any(func(id): return int(id) == outfit)
	return int(deck == line.deck) + int(matching_outfit) + int(keepsake in line.keepsakes) + int(order in line.drinks)

static func summary(deck: String, outfit: int, keepsake: String, order: String) -> String:
	var lines := PackedStringArray()
	for line: Dictionary in SETS:
		var count := pieces(line,deck,outfit,keepsake,order)
		if count == 0: continue
		lines.append("%s · %d/4 pieces%s\n2 pieces · +%d campaign points for %s.\n3 pieces · +%d on the first qualifying capture.\n4 pieces · Also rewards %s." %
			[line.name,count," while your order is served" if order in line.drinks else "",BASE,line.trigger,FIRST,line.expansion])
	if lines.size() > 1: lines.append("Only the strongest set pays on the same capture.")
	return "\n\n".join(lines)

static func reward(state: Dictionary, outfit: int, keepsake: String, service: Dictionary, capture: Dictionary) -> Dictionary:
	var order := ""
	for glass: Dictionary in service.get("servings",[]):
		if glass.status == "live" and glass.get("order",false): order = glass.id
	var best := {}
	for line: Dictionary in SETS:
		var count := pieces(line,state.color,outfit,keepsake,order)
		if count < 2: continue
		var applies := false
		match line.id:
			"boiler_shift":
				applies = capture.own_build or (count == 4 and capture.rival_build)
			"encore":
				applies = capture.streak >= (2 if count == 4 else 3)
			"counting_house":
				applies = capture.suits >= 3 or (count == 4 and completes_suits(state,capture.cards))
		if not applies: continue
		var first: bool = count >= 3 and not state.get("preparation_paid",{}).has(line.id)
		var points := BASE + (FIRST if first else 0)
		if points > best.get("points",0):
			best = {"id":line.id,"name":line.name,"points":points,"first":first}
	return best

static func completes_suits(state: Dictionary, cards: Array) -> bool:
	var suits: Dictionary = state.get("preparation_suits",{})
	if suits.size() == 4: return false
	var combined := suits.duplicate()
	for card: Dictionary in cards: combined[card.suit] = true
	return combined.size() == 4

static func settle(state: Dictionary, cards: Array, earned: Dictionary) -> void:
	var suits: Dictionary = state.get_or_add("preparation_suits",{})
	for card: Dictionary in cards: suits[card.suit] = true
	if earned.get("first",false):
		state.get_or_add("preparation_paid",{})[earned.id] = true
