extends RefCounted
## The collector and Observatory share one career record. Pieces use Collection ownership.

const DATA = preload("res://data/ladder_tide.json")
const STRANGER := "The Stranger"
const OPPONENT := "Cthulhu"
const SITE := {"id":"tide_observatory","name":"The Tide Observatory","type":"After hours"}
const TRADE_ITEM := {"id":"egg/surveyors_gauge","name":"The surveyor’s gauge","tier":4,
	"kind":"capture","condition":"haul","value":29,"art":"item_vault_appraisal"}
const EGG := {"id":"egg/assembled","name":"The assembled egg","tier":Collectibles.MYTHIC,"kind":"tide_egg",
	"cassino_points":2,"campaign_factor":2,"art_path":"res://assets/art/ladder_tide/assembled_egg.png",
	"provenance":"Its pointer gives the bearing to the Tide Observatory."}
const MINIMUM_MARGIN := 2
const PIECE_TIER := 5
const PIER_PIECE := "egg/catch"

static func book(game) -> Dictionary:
	return game.Ladder.book(game).get_or_add("tide_route",{})

static func pieces() -> Array:
	return DATA.data.pieces

static func catalogue() -> Array:
	var entries := []
	for index in pieces().size():
		entries.append(pieces()[index].merged({"kind":"fragment","tier":PIECE_TIER,"piece_art":index}))
	return entries

static func register_items(game) -> void:
	for entry: Dictionary in catalogue(): game.loot.register_keepsake(entry)
	game.loot.register_keepsake(TRADE_ITEM)
	game.loot.register_keepsake(EGG)

static func migrate(game) -> void:
	var record := book(game)
	if record.has("version"):
		assemble(game)
		if defeated(game): game.Wardrobe.grant(game,game.Wardrobe.CULTIST_ROBES)
		return
	record.version = 1
	var titles: Dictionary = game.Ladder.book(game).titles
	# Current careers can continue collecting. An already filed final stays final.
	if game.Ladder.complete(game):
		record.cutoff = "closed"
		return
	for entry: Dictionary in pieces():
		if entry.source in ["lock-in","salon"] and titles.has(entry.source): award(game,entry.id)

static func award(game, id: String) -> void:
	var record := book(game)
	var finds: Array = record.get_or_add("finds",[])
	if id in finds: return
	var owned: Dictionary = Collectibles.account(game.profile).owned
	if owned.has(id) or game.loot.gift(game.profile,id): finds.append(id)

static func has_found(game, id: String) -> bool:
	return id in book(game).get("finds",[]) or Collectibles.account(game.profile).owned.has(id)

static func title(game, site: String) -> void:
	for entry: Dictionary in pieces():
		if entry.source == site and site != "host": award(game,entry.id)
	if site != "host": return
	var record := book(game)
	if record.has("cutoff"): return
	var owned: Dictionary = Collectibles.account(game.profile).owned
	var qualifies := not record.has("sale") and pieces().slice(0,-1).all(func(piece): return owned.has(piece.id))
	record.cutoff = "qualified" if qualifies else "closed"
	if qualifies:
		award(game,pieces().back().id)
		assemble(game)

static func assemble(game) -> void:
	var record := book(game)
	if record.get("cutoff","") != "qualified" or record.has("sale") or owned_count(game) != pieces().size(): return
	var owned: Dictionary = Collectibles.account(game.profile).owned
	if not owned.has(EGG.id) and not game.loot.gift(game.profile,EGG.id): return
	var finds: Array = record.get_or_add("finds",[])
	for piece: Dictionary in pieces():
		owned.erase(piece.id)
		if not piece.id in finds: finds.append(piece.id)

static func owned_count(game) -> int:
	var owned: Dictionary = Collectibles.account(game.profile).owned
	return pieces().filter(func(piece): return owned.has(piece.id)).size()

static func can_visit(game) -> bool:
	var record := book(game)
	return record.get("cutoff","") == "qualified" and not record.has("sale") and Collectibles.account(game.profile).owned.has(EGG.id)

static func defeated(game) -> bool:
	return book(game).get("ending","") == "morning_count"

static func encore_due(game) -> bool:
	var record := book(game)
	if game.Ladder.Story.active(game) and record.get("resolution","") != "keep": return false
	return record.has("ending") and record.get("encore","") != "seen" and can_visit(game)

static func advance_encore(game, next: String) -> Error:
	if not encore_due(game) or not game.Ladder.can_prepare(game): return ERR_UNAVAILABLE
	var record := book(game)
	var old: String = record.get("encore","")
	if next != ("seen" if old == "refused" else "refused"): return ERR_UNAVAILABLE
	record.encore = next
	var error: Error = game.save()
	if error != OK:
		if old.is_empty(): record.erase("encore")
		else: record.encore = old
	return error

static func intro_due(game) -> bool:
	var record := book(game)
	return game.Ladder.book(game).titles.has("boiler") and not record.has("introduced") and not record.has("cutoff")

static func introduce(game) -> Error:
	if not intro_due(game) or not game.Ladder.can_prepare(game): return ERR_UNAVAILABLE
	var record := book(game)
	record.introduced = true
	var error: Error = game.save()
	if error != OK: record.erase("introduced")
	return error

static func offer(game) -> Dictionary:
	var record := book(game)
	if not record.has("introduced") or record.has("cutoff"): return {}
	if record.has("sale") and not game.Ladder.Story.active(game): return {}
	var finds: Array = record.get("finds",[])
	var refused: Dictionary = record.get("refused",{})
	var owned: Dictionary = Collectibles.account(game.profile).owned
	for index in finds.size():
		var id: String = finds[index]
		var line: String = DATA.data.offers.get(id,"")
		if not line.is_empty() and not refused.has(id) and owned.has(id):
			if game.Ladder.Story.active(game):
				if record.has("sale"):
					line = "I've been very pleased with the piece you sold me. Perhaps we can come to another arrangement.\n\n" + line
				elif refused.size() >= 3:
					line = "You've developed quite a collection yourself. I hadn't anticipated having competition.\n\n" + line
				elif not refused.is_empty():
					line = "I see you've acquired another. Would you consider parting with this one?\n\n" + line
			return {"id":id,"prize":TRADE_ITEM.id,"credits":18+index*4,"line":line}
	return {}

static func answer(game, id: String, sell: bool) -> Error:
	var proposal := offer(game)
	if proposal.is_empty() or proposal.id != id or not game.Ladder.can_prepare(game): return ERR_UNAVAILABLE
	var before: Dictionary = game.profile.duplicate(true)
	var record := book(game)
	if game.Ladder.Story.active(game):
		game.Ladder.Story.book(game).last_offer = int(proposal.credits)
	if sell:
		var owned: Dictionary = Collectibles.account(game.profile).owned
		owned.erase(id)
		game.loot.gift(game.profile,proposal.prize)
		game.Ladder.book(game).credits += int(proposal.credits)
		var sale := proposal.duplicate()
		sale.erase("line")
		if not record.has("sale"): record.sale = sale
		record.get_or_add("sales",{})[id] = sale
	else:
		record.get_or_add("refused",{})[id] = true
	var error: Error = game.save()
	if error != OK: game.profile = before
	return error

static func fixture(game) -> Dictionary:
	return {"id":"tide-observatory","kind":"occult","venue":SITE.id,"level":game.Ladder.sheets().size(),
		"opponents":[OPPONENT],"skills":[.92],"target":0,"number":1}

static func settle(game, row: Dictionary, forfeited: bool) -> void:
	var record := book(game)
	var rival: Dictionary = game.state.standings.filter(func(entry): return entry.seat == 1)[0]
	var margin := int(row.points)-int(rival.points)
	var won := not forfeited and margin >= MINIMUM_MARGIN
	var outcome := "forfeit" if forfeited else "win" if won else "draw" if margin == 0 else "loss"
	game.state.result = "cleared" if won else "lost"
	var receipt := {"venue":SITE.id,"label":SITE.name,"kind":"occult","outcome":outcome,"best":row.points,
		"runner":rival.points,"margin":margin,"place":row.place}
	game.state.ladder_result = receipt
	record.last_deal = receipt.duplicate()
	if won:
		record.ending = "morning_count"
		game.Wardrobe.grant(game,game.Wardrobe.CULTIST_ROBES)
		if not game.Ladder.Story.active(game):
			game.Ladder.book(game).letters.tide_morning = {"subject":"The morning count", "text":DATA.data.ending}

static func resolve(game, answer: String) -> Error:
	if not defeated(game) or book(game).has("resolution") or answer not in ["rescue","destroy","keep"]: return ERR_UNAVAILABLE
	var before: Dictionary = game.profile.duplicate(true)
	book(game).resolution = answer
	if answer == "destroy":
		var collection := Collectibles.account(game.profile)
		collection.owned.erase(EGG.id)
		if collection.equipped == EGG.id: collection.equipped = ""
	var summaries := {"rescue":"Len came home. He still remembers things that never happened here.",
		"destroy":"The instrument is broken. Len was still alive when you last saw him.",
		"keep":"You came back with the assembled egg. Len remained at the Observatory."}
	game.Ladder.book(game).letters.tide_morning = {"subject":"The morning count","text":summaries[answer]}
	var error: Error = game.save()
	if error != OK: game.profile = before
	return error
