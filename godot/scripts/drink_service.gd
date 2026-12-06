class_name DrinkService
extends RefCounted

enum Consumption { NONE, ALCOHOL_FREE, ALCOHOLIC }

const SUBSTITUTIONS = {"Ginger fizz": "ginger", "Chicory coffee": "coffee", "Bitter tonic": "tonic", "Strong station tea": "tea"}
const PRICE_STEPS := [5,7,10,15,20]
const QUALIFIER_MULTIPLIERS := [1.04, 1.08, 1.15, 1.24, 1.36, 1.50]
const SCORING_EFFECTS := ["base","add","factor","streak","sweep","build","face","low","variety","cassino","credit","risk"]
const TIMED_EFFECTS := ["streak","sweep","build","face","low","variety","cassino","risk"]
const CHAPTERS = {
	"cellar": "corner", "boiler": "corner", "billiards": "corner", "lock-in": "corner",
	"speakeasy": "lantern", "jazz": "lantern", "carriage": "lantern", "salon": "lantern",
	"casino": "palace", "penthouse": "palace", "vault": "palace", "host": "palace",
}

var content: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/drinks.json"))
var index := {}
var rng := RandomNumberGenerator.new()

func _init() -> void:
	rng.randomize()
	for drink in content.drinks:
		index[drink.id] = drink

static func artwork(art: GeneratedArt, drink: Dictionary) -> Texture2D:
	return Collectibles.texture(art,drink.get("art","drink_"+str(drink.id)))

static func tier(drink: Dictionary) -> int:
	if drink.has("tier"): return int(drink.tier)
	for step in PRICE_STEPS.size():
		if int(drink.cost) < PRICE_STEPS[step]: return step
	return PRICE_STEPS.size()

static func colour(drink: Dictionary) -> Color:
	return Collectibles.COLOURS[tier(drink)]

static func rarity(drink: Dictionary) -> String:
	return Collectibles.NAMES[tier(drink)]

static func campaign_order_duration(drink: Dictionary) -> int:
	var rounds := int(drink.duration)
	return int(drink.get("campaign_duration",rounds + (2 if rounds >= 3 else 0)))

static func qualifier_multiplier(drink: Dictionary) -> float:
	return QUALIFIER_MULTIPLIERS[tier(drink)]

static func qualifier_text(drink: Dictionary, use := "qualifier") -> String:
	return "×%.2f %s score while served." % [qualifier_multiplier(drink),use]

func scoring_order(service: Dictionary) -> Dictionary:
	var strongest := {}
	for glass: Dictionary in service.get("servings",[]):
		if glass.status == "live" and glass.get("order",false):
			var drink: Dictionary = index[glass.id]
			if strongest.is_empty() or tier(drink) > tier(strongest):
				strongest = drink
	return strongest

func scoring_order_name(service: Dictionary) -> String:
	return scoring_order(service).get("name","Served order")

func served_score_multiplier(service: Dictionary) -> float:
	var drink := scoring_order(service)
	return 1.0 if drink.is_empty() else qualifier_multiplier(drink)

static func house_tab_capture_weight(drink: Dictionary) -> float:
	return -minf(3.0,(1.5+.55*tier(drink))/float(drink.duration))

static func modifier(drink: Dictionary, qualifier: bool) -> Dictionary:
	return drink.get("qualifier",drink) if qualifier else drink

static func effect_text(drink: Dictionary, classic: bool, qualifier := false) -> String:
	if qualifier: return modifier(drink,true).text
	if not classic: return drink.text
	if drink.effect in SCORING_EFFECTS:
		return "Rivals give captures %.2f less weight. Cassino scoring is unchanged." % -house_tab_capture_weight(drink)
	if drink.effect == "ai_pressure":
		return "Rivals give captures 2.2 less weight. Cassino scoring is unchanged."
	if drink.effect == "ai_capture":
		return "Rivals give captures %s less weight." % str(-float(drink.value))
	return drink.text

func stats(profile: Dictionary) -> Dictionary:
	if not profile.has("drink_stats"):
		var recorded_clears := 0
		var recorded_bosses := 0
		for color in profile.colors.values():
			recorded_clears += int(color.get("cleared", 0))
			@warning_ignore("integer_division")
			recorded_bosses += int(color.get("cleared", 0)) / 4
		profile.drink_stats = {"clears": recorded_clears, "bosses": recorded_bosses, "visited": {}}
	return profile.drink_stats

func achievement_progress(profile: Dictionary, field: String) -> int:
	var career: Dictionary = profile.get("ladder",{})
	if career.has("titles") and field in ["clears","bosses"]:
		return career.titles.size()
	return int(stats(profile).get(field,0))

func available(venue: String, drink: Dictionary) -> bool:
	return venue in drink.venues

func is_house_drink(id: String) -> bool:
	return not index.get(id,{}).get("venues",[]).is_empty()

static func alcoholic(drink: Dictionary) -> bool:
	return drink.get("alcoholic",drink.group != "Soft drinks & coffee")

func unlocked(profile: Dictionary, drink: Dictionary) -> bool:
	if drink.unlock.is_empty():
		return true
	var achievement: Array = content.achievements[drink.unlock]
	return achievement_progress(profile,achievement[1]) >= int(achievement[2])

func requirement(profile: Dictionary, drink: Dictionary) -> String:
	if drink.unlock.is_empty():
		return ""
	if not unlocked(profile,drink): return "House special · undiscovered"
	var award: Array = content.achievements[drink.unlock]
	return "%s · %d/%d %s" % [award[0],achievement_progress(profile,award[1]),award[2],award[1].replace("_", " ")]

func new_match() -> Dictionary:
	return {"id": rng.randi(), "lap": 0, "streak": 0, "servings": [], "notice": "", "arrivals": 0}

func add(service: Dictionary, id: String, source: String, delay: int, order := false, extra_rounds := 0) -> void:
	service.servings.append({"id": id, "source": source, "due": service.lap + delay,
		"status": "pending", "remaining": 0, "order": order, "extra_rounds": extra_rounds})

func serve(service: Dictionary, profile: Dictionary) -> void:
	var arrived := []
	for glass in service.servings:
		if glass.status == "pending" and glass.due <= service.lap:
			glass.status = "live"
			glass.remaining = int(index[glass.id].duration) + int(glass.get("extra_rounds", 0))
			var record := stats(profile)
			record.served = int(record.get("served", 0)) + 1
			service.arrivals += 1
			arrived.append(index[glass.id].name)
	if not arrived.is_empty():
		service.notice = "Served · " + ", ".join(arrived)

func next_round(service: Dictionary, profile: Dictionary, finished := false) -> void:
	service.lap += 1
	for glass in service.servings:
		if glass.status == "live":
			glass.remaining -= 1
			if glass.remaining == 0:
				glass.status = "empty"
				service.notice = index[glass.id].name + " is empty"
	if not finished:
		serve(service, profile)

func legacy_gifts(old: Variant) -> Array:
	if old is Array:
		return old
	if old is Dictionary and SUBSTITUTIONS.has(old.get("name", "")):
		return [{"id": SUBSTITUTIONS[old.name], "source": "A visitor"}]
	return []

func random_gift(profile: Dictionary, venue: String) -> String:
	var menu: Array = content.drinks.filter(func(drink):
		return available(venue, drink) and unlocked(profile, drink) and drink.cost <= 8)
	return menu[rng.randi_range(0, menu.size() - 1)].id if not menu.is_empty() else ""

func score(service: Dictionary, context: Dictionary, qualifier := false) -> Dictionary:
	var tally := {"base": 0, "add": 0.0, "factor": 1.0, "credits": 0, "labels": []}
	for glass in service.servings:
		if glass.status != "live":
			continue
		var drink: Dictionary = index[glass.id]
		var effect := modifier(drink,qualifier)
		var value: float = effect.value
		var previous := [tally.base, tally.add, tally.factor, tally.credits]
		match effect.effect:
			"base": tally.base += int(value)
			"add": tally.add += value
			"factor": tally.factor *= value
			"sweep": tally.base += int(value) if context.sweep else 0
			"build": tally.base += int(value) if context.builds > 0 else 0
			"face": tally.base += int(value) if context.played.rank > 10 else 0
			"low": tally.base += int(value) if context.cards.any(func(card): return card.rank <= 2) else 0
			"variety": tally.add += value if context.suits >= int(drink.get("suits",3)) else 0.0
			"cassino": tally.base += int(value) if context.cassino else 0
			"credit": tally.credits += int(value)
			"streak": tally.add += value if context.streak >= 2 else 0.0
			"risk": tally.factor *= value if context.sweep else .65
			"haul": tally.base += int(value) if context.cards.size() >= 3 else 0
		if previous != [tally.base, tally.add, tally.factor, tally.credits]:
			tally.labels.append(drink.name)
	return tally

func tactics(service: Dictionary, classic: bool, qualifier := false) -> Dictionary:
	var result := {"capture": 0.0, "build": 0.0, "memory": 1.0, "pressure": 1.0}
	for glass in service.servings:
		if glass.status != "live":
			continue
		var drink := modifier(index[glass.id],qualifier)
		match drink.effect:
			"ai_capture":
				result.capture += drink.value
				if not classic:
					result["special_interest"] = maxf(-3.0, result.get("special_interest",0.0) + float(drink.value))
			"ai_build": result.build += drink.value
			"ai_memory": result.memory *= 1.0 + drink.value
			"ai_pressure":
				if classic:
					result.capture -= 2.2
				else:
					result.pressure *= 1.0 + drink.value
			_:
				if classic: result.capture += house_tab_capture_weight(drink)
	return result

func observe(profile: Dictionary, service: Dictionary, move: Dictionary, points: int) -> void:
	var record := stats(profile)
	if move.type == "trail":
		service.streak = 0
	elif move.type == "build":
		record.builds = int(record.get("builds", 0)) + 1
	elif move.type == "capture":
		service.streak += 1
		record.captures = int(record.get("captures", 0)) + 1
		record.sweeps = int(record.get("sweeps", 0)) + int(move.remaining.is_empty())
		record.faces = int(record.get("faces", 0)) + int(move.card.rank > 10)
		var cards := [move.card] + CassinoRules.cards_in(move.items)
		record.cassinos = int(record.get("cassinos", 0)) + cards.filter(func(card): return CassinoRules.scoring_id(card) in ["♦10", "♠2"]).size()
		record.streak = maxi(record.get("streak", 0), service.streak)
		record.best_capture = maxi(record.get("best_capture", 0), points)
