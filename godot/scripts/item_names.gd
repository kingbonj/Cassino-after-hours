extends RefCounted

const Loot = preload("res://scripts/collectibles.gd")
const Wardrobe = preload("res://scripts/wardrobe.gd")
const Supporters = preload("res://scripts/circuit_supporters.gd")
const Notes = preload("res://scripts/item_inspection_notes.gd")
static var tiers := {}
static var catalogue := {}
static var ladder_tiers := {}
static var names: RegEx

static func data(file: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/"+file+".json"))

static func normalise(title: String) -> String:
	return title.to_lower().replace("’","'")

static func register(title: String, tier: int, kind: String, value: Variant = "") -> void:
	if title.is_empty(): return
	var key := normalise(title)
	tiers[key] = tier
	catalogue[key] = [kind,value]

static func index_names() -> void:
	for title in Loot.JUNK.values()+Loot.SATCHEL_ART.keys(): register(title,0,"Junk")
	for entry in data("visitors"): register(entry.item,2,"Visitor keepsake",entry.name)
	var data_prizes: Dictionary = data("private_prizes")
	for who in data_prizes:
		register(data_prizes[who],3,"Challenge keepsake",who)
	for entry in data("harbour_visits").values(): register(entry.item,3,"Town keepsake",entry.id)
	for entry in data("witness_statements").values(): register(entry.exhibit,2,"Evidence",entry.aftermath_venue)
	for entry in data("personas").values():
		if entry.has("keepsake"): register(entry.keepsake,3,"Keepsake")
		register(entry.reward,4,"Character signature")
	for chapter in data("campaign").chapters:
		for venue in chapter.venues:
			var prize: String = venue.get("champion",{}).get("inlay","")
			register(prize,4,"Egg inlay")
	for title in preload("res://scripts/asylum.gd").GIFTS.values(): register(title,4,"Gallery keepsake",title)
	for prize: Dictionary in preload("res://data/ladder.json").data.asylum.prizes.values():
		register(prize.name,prize.tier,"Ladder keepsake",prize.merged({"kind":"capture"}))
	for who in Supporters.FANS:
		var fan: Dictionary = Supporters.FANS[who]
		register(fan.gift,3,"Supporter keepsake",who)
		register(fan.gift.trim_prefix("an ").trim_prefix("a "),3,"Supporter keepsake",who)
	for trail in preload("res://scripts/tide_clock.gd").TRAILS: register(trail[5],4,"Egg fragment")
	for alias in [preload("res://scripts/sail_loft.gd").GIFT,"brass No. 12","brass twelve","May’s brass twelve","May’s brass No. 12"]:
		register(alias,3,"Sail Loft keepsake")
	register("Silver lapel pin",3,"Lapel pin")
	register("Drinks voucher",2,"Voucher","Redeem it at a campaign bar.")
	register("Drink voucher",2,"Voucher","Redeem it at a campaign bar.")
	register("Hint voucher",2,"Voucher","Use it at the table to highlight a legal play.")
	register("Secret deck",5,"Deck","Reveals rival hands and adds three Cassino points to each capture. Equip it from your portrait at the apartment once you earn it.")
	register("The third proprietor’s key",5,"Gallery keepsake","The third proprietor’s key")
	register("Fabergé egg",5,"Tide Observatory key")
	register("Moby",5,"Keepsake")
	for item in DealItems.SIGNATURES.values(): register(item.name,-1,"Table item",item.text)
	var fishing = preload("res://scripts/pier_fishing.gd")
	for fish in fishing.SPECIES: register(fish[0],[0,2,3,4,5][fish[1]],"Catch","Logged in the Catch Book at Sunset Pier.")
	for id in fishing.FINDS:
		var title: String = fishing.FINDS[id]
		if not tiers.has(normalise(title)):
			register(title,3 if id == "chest" else (2 if id in fishing.KEEPSAKES else 0),"Pier find")
	for i in Wardrobe.CLOTHES.size():
		var garment: Array = Wardrobe.CLOTHES[i]
		register(garment[0],Wardrobe.rarity(i),"Clothing",i)
	register(Wardrobe.CTHULHU_ROBES_NAME,5,"Clothing",Wardrobe.CULTIST_ROBES)
	for event: Dictionary in preload("res://data/festivals.json").data.values():
		register(event.legendary,5,"Card back","Equip it in Journal → Collection to use it at campaign tables.")
		register(event.souvenir[0],1,"Festival souvenir",event.ladder_souvenir_note)
		ladder_tiers[normalise(event.souvenir[0])] = 2
	for id: String in fishing.KEEPSAKES:
		var prize: Dictionary = fishing.keepsake(id)
		ladder_tiers[normalise(prize.name)] = prize.tier
	for rod: Dictionary in fishing.Gear.rods(): register(rod.name,rod.tier,"Ladder keepsake",rod)
	# The loot catalogue owns the rarity and effect of items listed in both systems.
	for entry in data("collectibles"): register(entry.name,int(entry.tier),"Collectible",entry)
	for entry: Dictionary in preload("res://data/ladder_keepsakes.json").data:
		var key := normalise(entry.name)
		ladder_tiers[key] = entry.tier
		if not catalogue.has(key): register(entry.name,entry.tier,"Ladder keepsake",entry)
	var egg: Dictionary = preload("res://scripts/ladder_tide.gd").EGG
	register(egg.name,5,"Tide Observatory key")
	ladder_tiers[normalise(egg.name)] = egg.tier
	var alternatives := tiers.keys()
	alternatives.sort_custom(func(a,b): return a.length() > b.length())
	for i in alternatives.size():
		alternatives[i] = "\\Q"+alternatives[i].replace("’","'").replace("'","\\E['’]\\Q")+"\\E"
	names = RegEx.create_from_string("(?i)(?<![\\p{L}\\p{N}_])(?:"+"|".join(alternatives)+")(?![\\p{L}\\p{N}_])")

static func mentions(copy: String) -> Array[RegExMatch]:
	if names == null: index_names()
	return names.search_all(copy)

static func colour(title: String, fallback := Color.WHITE, game = null) -> Color:
	var tier := rarity(title)
	if game != null and game.Ladder.active(game): tier = ladder_tiers.get(normalise(title),tier)
	return Loot.COLOURS[tier] if tier in range(Loot.COLOURS.size()) else fallback

static func rarity(title: String, fallback := -1) -> int:
	if names == null: index_names()
	return int(tiers.get(normalise(title),fallback))

static func bind_context(surface: Control, game) -> void:
	surface.set_meta(&"item_inspection_game",weakref(game))

static func context(node: Node) -> Variant:
	while node:
		if node.has_meta(&"item_inspection_game"): return node.get_meta(&"item_inspection_game").get_ref()
		node = node.get_parent()
	return null

static func tooltip(title: String, game = null) -> String:
	if names == null: index_names()
	var key := normalise(title)
	if not catalogue.has(key): return ""
	var entry: Array = catalogue[key]
	var kind: String = entry[0]
	var value: Variant = entry[1]
	if game != null and game.Ladder.active(game):
		for item: Dictionary in game.loot.by_id.values():
			if item.kind != "signature" and normalise(item.name) == key: return Notes.with_note(Loot.tooltip(item,"",true))
		if kind == "Card back":
			return Notes.with_note(title+"\nEquip it under Card back in Loadout.")
	if kind == "Ladder keepsake": return Notes.with_note(Loot.tooltip(value,"",true))
	if kind == "Collectible": return Notes.with_note(Loot.tooltip(value))
	var detail := ""
	var campaign: bool = game != null and not game.state.is_empty() and not game.is_classic()
	match kind:
		"Clothing":
			if game != null and game.Ladder.active(game):
				detail = without_heading(Wardrobe.use_tooltip(game,value))+"\nEquip in Loadout."
			else:
				detail = Wardrobe.USE[Wardrobe.CLOTHES[value][3]]
				if campaign: detail = without_heading(Wardrobe.use_tooltip(game,value))
				detail += "\nEquip in Apartment → Wardrobe."
		"Lapel pin":
			detail = without_heading(Wardrobe.pin_tooltip(game)) if campaign else "Pin it to evening dress in Apartment → Wardrobe for entry to the final public table."
		"Gallery keepsake":
			detail = game.Asylum.gift_use(game,value) if campaign else "See Journal → Collection for its use at the Asylum."
		"Egg fragment","Egg inlay":
			detail = "Fits the Fabergé egg."
			if campaign:
				var inlay := kind == "Egg inlay"
				var record: Dictionary = game.Tide.book(game)
				var collected: Array = record.get("inlays",{}).values() if inlay else record.fragments
				var owned := collected.any(func(piece): return normalise(str(piece)) == key)
				detail = game.Tide.piece_use(game,inlay,not owned)
				if detail.is_empty(): detail = "Fitted to the Fabergé egg."
		"Tide Observatory key":
			detail = game.Tide.observatory_objective(game) if campaign and game.Tide.book(game).egg else "Present the assembled egg at the Tide Observatory."
		"Town keepsake":
			detail = without_heading(game.Town.keepsake_tip(game,value)) if campaign else "See Journal → Collection for where to use it."
		"Sail Loft keepsake":
			detail = without_heading(game.SailLoft.gift_tip(game)) if campaign else "Show May’s brass check to Gus at the Boiler Room."
		"Supporter keepsake":
			detail = without_heading(game.Following.Supporters.gift_tooltip(game,value,title)) if campaign else "A gift from %s. Find it in Journal → Collection." % value
		"Challenge keepsake": detail = "Win a private deal against %s to earn it." % value
		"Visitor keepsake": detail = "A keepsake from %s." % value
		"Evidence": detail = "Review its case and the current handover instructions in Journal → Threads."
		"Junk": detail = "A buyer visiting your table pays 3 credits for a piece from your satchel."
		"Character signature": detail = "Equip it in Main Menu → Collection → Items for its portrait and hand accent."
		_: detail = str(value)
	var tier: int = tiers[key]
	return Notes.with_note(title + "\n" + (Loot.NAMES[tier] + " · " if tier >= 0 else "") + kind + ("\n" + detail if not detail.is_empty() else ""))

static func without_heading(copy: String) -> String:
	var start := copy.find("\n")
	return copy.substr(start+1) if start >= 0 else copy

static func append(label: RichTextLabel, copy: String, game = null, interactive := false) -> void:
	var cursor := 0
	for hit in mentions(copy):
		label.add_text(copy.substr(cursor,hit.get_start()-cursor))
		var title := hit.get_string()
		if interactive:
			label.mouse_filter = Control.MOUSE_FILTER_PASS
			label.push_meta(title,RichTextLabel.META_UNDERLINE_NEVER,tooltip(title,game))
		var ranked: bool = tiers[normalise(title)] >= 0
		if ranked: label.push_color(colour(title))
		label.add_text(title)
		if ranked: label.pop()
		if interactive: label.pop()
		cursor = hit.get_end()
	label.add_text(copy.substr(cursor))
