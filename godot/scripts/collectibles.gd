class_name Collectibles
extends RefCounted

static var playing_cards := preload("res://scripts/playing_card_art.gd").new()
const FishingGear = preload("res://scripts/fishing_gear.gd")
const CARD_EDITIONS := ["classic", "white", "green", "blue", "violet", "orange"]

const MYTHIC := 6
const NAMES := ["Grey", "White", "Green", "Blue", "Purple", "Orange", "Mythic"]
const COLOURS := [Color("#a4a1ac"), Color("#f4ede1"), Color("#64d889"),
	Color("#65b8ff"), Color("#c28afa"), Color("#ffa54e"), Color("#f46c73")]
const JUNK := {
	"bent_bottle_cap": "Bent Bottle Cap", "soggy_matchbook": "Soggy Matchbook",
	"broken_button": "Broken Button", "torn_coat_check": "Torn Coat Check",
	"bent_paperclip": "Bent Paperclip", "cork_crumbs": "Cork Crumbs",
}
const SATCHEL_ART := {
	"Brass clip with no seal": "junk_brass_clip", "Expired floor pass": "junk_expired_pass",
	"Plain tinted glass": "junk_tinted_glass",
}

const ODDS := [36, 28, 18, 11, 6, 1]
const COLLECTION_FINISH_THRESHOLD := 90
const CAMPAIGN_DUPLICATE_LIMIT := 20
const TYPES := {"style": "Accessory", "pet": "Pet", "companion": "Companion", "capture": "Skill",
	"signature": "Character signature", "tactic": "Rival debuff", "card": "Card", "drink": "Special drink", "ace": "Skill", "xray": "Skill",
	"keepsake": "Keepsake", "tide_egg": "Table item", "fishing_rod": "Fishing rod"}
const CONDITIONS := {"low": "with an ace or two", "special": "including Big or Little Cassino",
	"first": "on your first capture of each deal", "haul": "taking 3+ cards from the table", "sweep": "on a sweep",
	"face": "when playing a court card", "streak": "at streak 3 or higher", "build": "taking a build",
	"any": "per capture", "ace": "with an ace", "spades": "with 2+ spades", "red": "with all red cards",
	"black": "with all black cards", "mixed": "with 3+ suits", "relay": "when switching between court and pip cards",
	"last": "on a capture with the last card in your hand", "own_build": "taking your own build",
	"rival_build": "taking a rival’s build"}
const ICONS := {"style": "loot_pin", "pet": "loot_cat", "companion": "loot_owl", "capture": "loot_pin",
	"tactic": "loot_glasses", "card": "loot_card", "drink": "loot_drink", "ace": "loot_ace", "xray": "loot_glasses"}
const FALLBACKS := {"loot_closed": "ticket", "loot_open": "chip", "loot_pin": "chip",
	"loot_cat": "highlight", "loot_owl": "spark", "loot_glasses": "highlight", "loot_card": "card_face",
	"loot_drink": "drink_velvet_rope", "loot_ace": "card_back"}
const GLASSES := {"base": "mug", "low": "tumbler", "build": "tumbler", "sweep": "coupe", "face": "coupe", "factor": "coupe"}

var catalog: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/collectibles.json"))
var by_id := {}
var signatures := []
var tiers := [[], [], [], [], [], []]
const Personas = preload("res://scripts/personas.gd")
var rng := RandomNumberGenerator.new()
var junk_rng := RandomNumberGenerator.new()

func _init() -> void:
	rng.randomize()
	junk_rng.randomize()
	for entry in catalog:
		by_id[entry.id] = entry
		tiers[entry.tier].append(entry.id)
	var characters := Personas.new()
	for actor in characters.entries:
		var id := "signature:" + str(actor)
		var entry := {"id": id, "name": characters.entries[actor].reward,
			"kind": "signature", "tier": 4, "art": "signature_" + str(actor)}
		by_id[id] = entry
		signatures.append(entry)

static func account(profile: Dictionary) -> Dictionary:
	var collection: Dictionary = profile.get_or_add("collectibles", {"owned": {}, "equipped": ""})
	collection.merge({"junk": {}, "empty_draws": 0})
	return collection

func discovered(profile: Dictionary) -> int:
	var owned: Dictionary = account(profile).owned
	return catalog.filter(func(entry): return owned.has(entry.id)).size()

func gift(profile: Dictionary, id: String) -> bool:
	var owned: Dictionary = account(profile).owned
	if not by_id.has(id) or owned.has(id):
		return false
	owned[id] = 1
	return true

static func rarity(roll: int) -> int:
	for tier in range(ODDS.size()):
		if roll < ODDS[tier]:
			return tier
		roll -= ODDS[tier]
	return ODDS.size() - 1

func roll_reward(profile: Dictionary, source: String, campaign_victory := false) -> Dictionary:
	var collection := account(profile)
	var tier := rarity(rng.randi_range(0, 99))
	var options: Array = tiers[tier]
	var id: String = options[rng.randi_range(0, options.size() - 1)]
	var duplicate: bool = collection.owned.has(id)
	if campaign_victory:
		var missing: Array = catalog.filter(func(entry): return not collection.owned.has(entry.id))
		if duplicate and not missing.is_empty() and catalog.size() - missing.size() >= COLLECTION_FINISH_THRESHOLD:
			collection.victory_duplicates = int(collection.get("victory_duplicates",0)) + 1
			if collection.victory_duplicates >= CAMPAIGN_DUPLICATE_LIMIT:
				var discovery: Dictionary = missing[rng.randi_range(0,missing.size() - 1)]
				id = discovery.id
				tier = int(discovery.tier)
				duplicate = false
		if not duplicate or missing.is_empty(): collection.erase("victory_duplicates")
	var reward := {"id": id, "tier": tier, "source": source, "duplicate": duplicate}
	if not duplicate:
		collection.owned[id] = 1
		return reward
	var kinds := JUNK.keys()
	var index := junk_rng.randi_range(0, kinds.size())
	if index == kinds.size():
		reward.familiar = collection.empty_draws > 0
		collection.empty_draws += 1
		reward.junk = ""
	else:
		var junk: String = kinds[index]
		reward.familiar = collection.junk.has(junk)
		collection.junk[junk] = int(collection.junk.get(junk, 0)) + 1
		reward.junk = junk
	return reward

func duplicate_chance(owned: Dictionary) -> float:
	var chance := 0.0
	for tier in range(ODDS.size()):
		var found: int = tiers[tier].filter(func(id): return owned.has(id)).size()
		chance += ODDS[tier] * float(found) / tiers[tier].size()
	return chance


func equip(profile: Dictionary, id: String) -> bool:
	var collection := account(profile)
	if not id.is_empty() and (not by_id.has(id) or not collection.owned.has(id)):
		return false
	collection.equipped = id
	return true

func item(id: String) -> Dictionary:
	return by_id.get(id, {})

func register_keepsake(entry: Dictionary) -> void:
	by_id[entry.id] = entry

func apply_ladder_perks() -> void:
	for entry: Dictionary in catalog:
		if entry.has("ladder"):
			entry.merge(entry.ladder,true)
		if entry.kind == "xray":
			entry.full_hand = true

static func texture(art: GeneratedArt, key: String) -> Texture2D:
	var generated := art.texture(key)
	return generated if generated else art.texture(FALLBACKS.get(key, "chip"))

static func icon(art: GeneratedArt, entry: Dictionary) -> Texture2D:
	if entry.get("kind") == "fishing_rod": return FishingGear.artwork(int(entry.tier),true)
	if entry.has("art_path"): return load(entry.art_path)
	if entry.has("piece_art"):
		var atlas := AtlasTexture.new()
		atlas.atlas = load("res://assets/art/ladder_tide/egg_fragments.png")
		if atlas.atlas:
			var columns := [0,418,817,1254]
			var index: int = entry.piece_art
			var column := index%3
			var row := floori(index/3.0)
			atlas.region = Rect2(columns[column],418*row,columns[column+1]-columns[column],418)
			atlas.filter_clip = true
			return atlas
	if entry.has("festival_art"):
		var source: Array = entry.festival_art
		return load("res://scripts/festivals.gd").artwork(source[0],source[1])
	if entry.get("kind") == "keepsake" and not entry.has("art"): return null
	if entry.get("kind") == "card":
		var slot: String = entry.slot
		return playing_cards.face(CARD_EDITIONS[entry.tier], {"rank":int(slot.substr(1)), "suit":slot.left(1)})
	return texture(art, entry.get("art", ICONS.get(entry.get("kind", ""), "loot_pin")))

static func text(entry: Dictionary) -> String:
	var effect := effect_text(entry)
	return effect + " " + str(entry.provenance) if entry.has("provenance") else effect

static func rarity_name(entry: Dictionary) -> String:
	return FishingGear.RARITY_NAMES[entry.tier] if entry.kind == "fishing_rod" else NAMES[entry.tier]

static func tooltip(entry: Dictionary, status := "", ladder := false) -> String:
	if entry.kind == "fragment": return entry.name+"\nLegendary · Engraved piece\n"+entry.text
	if entry.kind == "fishing_rod":
		return "%s\n%s · Fishing rod\n%s\n%s" % [entry.name,rarity_name(entry),effect_text(entry,ladder),FishingGear.pair_text(int(entry.tier))]
	var category := "%s · %s" % [NAMES[entry.tier], TYPES[entry.kind]]
	if not status.is_empty(): category += " · " + status
	var lines := [entry.name, category]
	if status != "Equipped for this deal":
		lines.append("Equip in Loadout for your next match." if ladder else "Equip in Main Menu → Collection → Items for your next campaign deal.")
	lines.append(effect_text(entry,ladder))
	if entry.has("provenance"): lines.append(entry.provenance)
	return "\n".join(lines)

static func hover(target: Control, tip: String) -> void:
	target.tooltip_text = tip
	if target.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		target.mouse_filter = Control.MOUSE_FILTER_PASS

static func capture_value(entry: Dictionary, ladder: bool) -> int:
	var base := int(entry.value)
	if not ladder: return base
	var tier := clampi(int(entry.get("tier",0)),0,5)
	var adjusted := maxi(1,roundi(base * [.60,.70,.95,1.22,1.60,2.05][tier]))
	if entry.get("condition","") == "any":
		return mini(adjusted,[1,3,5,9,15,23][tier])
	return adjusted

static func effect_text(entry: Dictionary, ladder := false) -> String:
	match entry.kind:
		"fishing_rod": return FishingGear.length_text(int(entry.tier))
		"tide_egg":
			return "Turning Tide · Once per deal, arm the egg. Your next capture earns +%d Cassino points and ×%d campaign score." % [entry.cassino_points,entry.campaign_factor]
		"keepsake": return "Displayed in your Career Record and Match Details when equipped."
		"signature": return "A character’s signature keepsake. Displays their portrait and a purple hand accent."
		"style", "pet", "companion", "capture":
			if entry.has("condition"):
				return "+%d %s %s." % [capture_value(entry,ladder),"campaign points" if ladder else "base",CONDITIONS[entry.condition]]
			match entry.kind:
				"style": return "Wear it to change your hand-panel accent and display the lapel charm."
				"pet": return "A small pet sits beside your hand. Cosmetic."
				"companion": return "A companion joins you at your seat. Cosmetic."
		"tactic": return "Rivals are less inclined to %s, by %.1f preference points." % [entry.condition, -entry.value]
		"card":
			return "%s%s gains +%d %s whenever it joins your capture." % [CassinoRules.RANKS[int(entry.slot.substr(1))],entry.slot.left(1),capture_value(entry,ladder),"campaign points" if ladder else "base"]
		"drink":
			var perk: String
			match entry.effect:
				"factor": perk = "×%.2f multiplier" % entry.value
				"base": perk = "+%d base per capture" % entry.value
				"build": perk = "+%d base when taking a build" % entry.value
				"face": perk = "+%d base when playing a court card" % entry.value
				"sweep": perk = "+%d base on a sweep" % entry.value
				_: perk = "+%d base when capturing an ace or two" % entry.value
			return "Equipping queues a serving automatically. It arrives after one round and lasts %d rounds. %s." % [entry.duration, perk]
		"ace": return "On your turn, select a non-ace in your hand and choose Use beside your hand to swap it for an undealt ace. Once per deal."
		"xray":
			return "Use once per deal to see the next rival’s hand until they play." if entry.get("full_hand",false) else "On your turn, choose Use beside your hand to see one card held by the next rival. Once per deal."
	return ""

static func recipe(entry: Dictionary) -> Dictionary:
	return {"id": entry.id, "name": entry.name, "glass": GLASSES[entry.effect], "group": "Collection recipes",
		"duration": entry.duration, "value": entry.value, "effect": entry.effect, "delay": 1,
		"cost": 0, "tier": entry.tier, "unlock": "", "venues": [], "alcoholic":entry.alcoholic,
		"art": entry.get("art", "loot_drink"), "text": text(entry)}

static func points(entry: Dictionary, context: Dictionary, ladder := false) -> int:
	match entry.get("kind", ""):
		"card":
			return capture_value(entry,ladder) if context.cards.any(func(card): return card.id == entry.slot) else 0
		"capture", "style", "pet", "companion":
			var applies := false
			match entry.get("condition", ""):
				"low": applies = context.cards.any(func(card): return card.rank <= 2)
				"special": applies = context.cassino
				"first": applies = context.captures == 1
				"haul": applies = context.cards.size() >= 4
				"sweep": applies = context.sweep
				"face": applies = context.played.rank > 10
				"streak": applies = context.streak >= 3
				"build": applies = context.builds > 0
				"any": applies = true
				"ace": applies = context.cards.any(func(card): return card.rank == 1)
				"spades": applies = context.cards.filter(func(card): return card.suit == "♠").size() >= 2
				"red": applies = context.cards.all(func(card): return card.suit in ["♥","♦"])
				"black": applies = context.cards.all(func(card): return card.suit in ["♣","♠"])
				"mixed": applies = context.suits >= 3
				"relay": applies = context.relay
				"last": applies = context.held.is_empty()
				"own_build": applies = context.own_build
				"rival_build": applies = context.rival_build
			return capture_value(entry,ladder) if applies else 0
	return 0
