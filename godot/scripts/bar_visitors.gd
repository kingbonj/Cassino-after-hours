class_name BarVisitors
extends RefCounted

const Weekly = preload("res://scripts/weekly_routines.gd")
const TRADING_STOPS = {"carriage":"osric","vault":"marnie"}
# Regulars favour their own house. The rest of a venue's pool comes from the
# visitor catalogue's established crossover stops.
const REGULARS = {
	"cellar":["osric","cress","milo"], "boiler":["agnes","moss","ida"],
	"billiards":["gideon","hollis","otto"], "lock-in":["edwin","juno","iris"],
	"speakeasy":["maris","ida","vera"], "jazz":["ren","vera","silas"],
	"carriage":["osric","ren","bea"], "salon":["juno","odette","hollis"],
	"casino":["agnes","ida","lev"], "penthouse":["marnie","vera","suri"],
	"vault":["iris","marnie","elspeth"], "host":["odette","suri","iris"]
}

# One district room or annex per public address. These are the members who
# play drop-in games. Booked qualifiers and finals name their own opponents.
const PRIVATE_MEMBERS = {
	"cellar":["osric","cress"], "boiler":["moss","agnes"], "billiards":["gideon","hollis"],
	"lock-in":["edwin","iris"], "speakeasy":["ida","vera"], "jazz":["vera","ren"],
	"carriage":["ren","bea"], "salon":["juno","odette"], "casino":["agnes","ida"],
	"penthouse":["marnie","suri"], "vault":["iris","elspeth"], "host":["odette","iris"]
}
const TRAITS = {"poacher": "poacher", "sweeper": "sweeper", "controller": "controller"}
const FAMILIES = ["ledger", "palette", "salvage", "cadence", "witness", "afterglow",
	"broom", "spectrum", "payback", "keystone", "relay", "freight", "collateral", "page",
	"cradle", "cargo", "depot", "commission", "reverse", "till", "draft", "facets"]
const DRINKS = {
	"steady": "+16 base on your first three captures",
	"tempo": "+0.25 multiplier starting on your second capture in a streak",
	"sweep": "+30 base when you sweep",
}

var catalog: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/visitors.json"))
var rng := RandomNumberGenerator.new()

func _init() -> void:
	rng.randomize()

func npc(id: String) -> Dictionary:
	for visitor in catalog:
		if visitor.id == id:
			return visitor
	return {}

func add_prints(deck: Dictionary, color_index: int) -> void:
	deck.visitor_prizes = {}
	for index in range(catalog.size()):
		var guest: Dictionary = catalog[index]
		var slot_index := (index * 19 + color_index * 7) % 52
		@warning_ignore("integer_division")
		var slot: String = CassinoRules.SUITS[slot_index / 13] + str(slot_index % 13 + 1)
		var id := slot + "/visitor-" + str(guest.id)
		var family: String = FAMILIES[index]
		var seal: Variant = "echo" if guest.offer == "duel" else "reserve" if guest.offer == "tip" else null
		var text := "+25 base when captured · " + str(CampaignVariation.FAMILY_TEXT[family])
		if seal == "echo":
			text += " Echo seal scores this card twice on a sweep."
		elif seal == "reserve":
			text += " Reserve seal adds +0.15 multiplier while held on a different capture."
		deck.variants[id] = {"id": id, "slot": slot, "name": str(guest.item).replace(" print"," card"), "base": 25,
			"factor": 1.0, "family": family, "seal": seal, "risk": false, "text": text}
		deck.visitor_prizes[guest.id] = id

func venue_pool(venue: String) -> Array:
	var pool: Array = REGULARS.get(venue, []).duplicate()
	for visitor in catalog:
		if venue in visitor.venues and visitor.id not in pool:
			pool.append(visitor.id)
	return pool

func guests(collection: Dictionary, venue: String, level: int, exclude: String, night: int, posts := {}) -> Array:
	var schedules: Dictionary = collection.visitors.schedule
	var pool := venue_pool(venue)
	var usual := Weekly.all(null,night)
	var present := []
	for guest: Dictionary in catalog:
		if guest.id == exclude: continue
		if posts.get(guest.id,usual.get(guest.name,"")) == venue:
			present.append(guest.id)
	# Preserve the order of familiar faces on a return visit or older save.
	# A saved seat order cannot bring back somebody who is no longer here.
	var saved: Dictionary = schedules.get(venue,{})
	if saved.get("night",-1) == night:
		var ordered: Array = saved.get("ids",[]).filter(func(id): return id in present)
		for id in present:
			if id not in ordered: ordered.append(id)
		present = ordered
	if saved.get("night",-1) != night or saved.get("ids",[]) != present:
		schedules[venue] = {"night":night,"ids":present.duplicate()}

	var key := str(level)
	var offers: Dictionary = collection.visitors.get_or_add("offers", {}).get_or_add(key, {})
	var meetings: Dictionary = collection.visitors.get("meetings", {}).get(key, {})
	# The legacy schedule stored the whole floor by level. Preserve open
	# commissions from it and from this night without freezing casual callers.
	var reserved: Array = schedules.get_or_add(key, [])
	for id in present:
		if not offers.has(id):
			offers[id] = id == TRADING_STOPS.get(venue, "") or hash([venue, night, id, level]) % 100 < 58
		if npc(id).offer == "quest" and offers[id] and id not in reserved:
			reserved.append(id)
	for id in reserved:
		if id != exclude and id in pool and id not in present and posts.get(id,venue) == venue and npc(id).offer == "quest" and offers.get(id, true) and meetings.get(id, {}).get("status", "open") == "open":
			present.append(id)
	return present

func has_offer(collection: Dictionary, id: String, level: int) -> bool:
	return collection.visitors.get("offers", {}).get(str(level), {}).get(id, true)

func meeting(collection: Dictionary, id: String, level: int) -> Dictionary:
	var table: Dictionary = collection.visitors.meetings.get_or_add(str(level), {})
	if not table.has(id):
		var visitor := npc(id)
		var history: Dictionary = collection.visitors.bonds.get_or_add(id, {"visits": 0, "regard": 0, "last": ""})
		var line: int = history.visits % visitor.dialogue.size()
		var memory := ""
		if not history.last.is_empty():
			memory = "Last time, " + str(history.last) + " "
		table[id] = {"line": line, "status": "open", "memory": memory, "outcome": ""}
		history.visits += 1
	return table[id]

func remember(collection: Dictionary, id: String, level: int, result: String, regard: int) -> void:
	var visit := meeting(collection, id, level)
	visit.outcome = result
	visit.status = "closed"
	var history: Dictionary = collection.visitors.bonds[id]
	history.regard = clampi(history.regard + regard, -6, 6)
	history.last = result

func record_item(collection: Dictionary, visitor: Dictionary) -> void:
	collection.visitors.items[visitor.item] = int(collection.visitors.items.get(visitor.item, 0)) + 1

func keepsake_tooltip(name: String, count: int, giver := "") -> String:
	if giver.is_empty():
		for visitor in catalog:
			if visitor.item == name:
				giver = visitor.name
				break
	var source := "Visitor keepsake" if giver.is_empty() else "Keepsake from " + giver
	return "%s\n%s · ×%d collected" % [name,source,count]

func pending_drink(collection: Dictionary, level: int) -> Dictionary:
	return collection.visitors.drinks.get(str(level + 1), {})

static func drink_score(drink: Dictionary, context: Dictionary) -> Dictionary:
	var payoff := {"base": 0, "add": 0.0}
	match drink.get("trait", ""):
		"steady": payoff.base = 16 if context.captures <= 3 else 0
		"tempo": payoff.add = .25 if context.streak >= 2 else 0.0
		"sweep": payoff.base = 30 if context.sweep else 0
	return payoff
