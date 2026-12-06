extends RefCounted
## Career itinerary, economy and results. Cassino deals and scoring remain in Campaign.
const DATA = preload("res://data/ladder.json")
const VERSION := 2
const SAVE := "user://ladder-v02.save"
const Wardrobe = preload("res://scripts/wardrobe.gd")
const Collectibles = preload("res://scripts/collectibles.gd")
const DealItems = preload("res://scripts/deal_items.gd")
const ItemNames = preload("res://scripts/item_names.gd")
const Fishing = preload("res://scripts/pier_fishing.gd")
const FishingGear = Fishing.Gear
const Changes = preload("res://scripts/deck_changes.gd")
const Storage = preload("res://scripts/career_storage.gd")
const TideRoute = preload("res://scripts/ladder_tide.gd")
const Story = preload("res://scripts/ladder_story.gd")
const TitleReport = preload("res://scripts/gazette_title_report.gd")
const Sets = preload("res://scripts/campaign_sets.gd")
const CLEAN_CIRCUIT := "unmodified_circuit"
const STARTER_DECK := "standard"
const SCARLET_RING := "scarlet_ring"
const ROUTE_REVISION := 1
const BOX_TIERS := {"standard":0,"uncommon":2,"rare":3,"epic":4,"legendary":5}
const LEGACY_TITLE_BOX_REFUND := 13
const ASYLUM_AFTER := 6
const ASYLUM_SITE := {"id":"asylum","name":"The Asylum","type":"Private Cassino gallery"}
const ASYLUM_TROPHY = preload("res://assets/art/asylum_badge.png")
const TROPHIES = preload("res://assets/art/campaign_trophies.png")
const HEAT_FOCUS := {
	"hold_build": {"name":"Hold your build", "trigger":"Capture a build you own", "base":24, "drink":"build"},
	"take_build": {"name":"Take their build", "trigger":"Capture a rival’s build", "base":30, "drink":"build"},
	"stay_in_time": {"name":"Stay in time", "trigger":"Make a second capture in a row or longer", "base":14, "drink":"streak"},
	"long_run": {"name":"Keep the run going", "trigger":"Make a third capture in a row or longer", "base":24, "drink":"streak"},
}
const TROPHY_REGIONS := [
	Rect2(84,58,273,291), Rect2(413,58,285,291), Rect2(783,58,238,291), Rect2(1112,58,273,291),
	Rect2(132,379,171,311), Rect2(434,379,239,311), Rect2(739,379,317,311), Rect2(1100,379,292,311),
	Rect2(110,707,193,337), Rect2(406,707,267,337), Rect2(734,707,319,337), Rect2(1102,707,290,337),
]

static func active(game) -> bool:
	return game.profile.get("ladder",{}).get("version",0) == VERSION

static func fixture_active(game) -> bool:
	return game.state.get("mode","") == "ladder" and game.state.has("ladder_fixture")

static func is_qualifier(fixture: Dictionary) -> bool:
	return fixture.get("kind","") == "heat"

static func card_count_title(game) -> bool:
	return fixture_active(game) and game.state.ladder_fixture.kind == "boss"

static func book(game) -> Dictionary:
	return game.profile.ladder

static func sheets() -> Array:
	return DATA.data.venues

static func circuit_opponents(game) -> Array:
	var names := {}
	for venue: Dictionary in sheets():
		for fixture: Dictionary in venue.qualifiers+[venue.boss]:
			for actor: String in fixture.opponents: names[actor] = true
	for host: String in game.Asylum.SISTERS:
		names[game.guests.cast[host].name] = true
	return names.keys()

static func sheet(level: int) -> Dictionary:
	return sheets()[clampi(level - 1,0,sheets().size()-1)]

static func venue_at(game, level: int) -> Dictionary:
	var row := sheet(level)
	return row.room if row.has("room") else venue_named(game,row.venue)

static func venue_named(game, site: String) -> Dictionary:
	for row: Dictionary in sheets():
		if row.venue == site and row.has("room"): return row.room
	for chapter: Dictionary in game.content.chapters:
		for venue: Dictionary in chapter.venues:
			if venue.id == site: return venue
	return {}

static func deck_catalogue(game) -> Array:
	return [game.color(STARTER_DECK)] + game.colors().filter(func(deck): return deck.id != STARTER_DECK)

static func reward_site(id: String) -> String:
	if id.is_empty(): return ""
	for row: Dictionary in sheets():
		if row.get("deck_reward", "") == id: return row.venue
	return ""

static func unlock_description(game, id: String) -> String:
	if id == "secret": return "Locked"
	for index in sheets().size():
		if sheet(index+1).get("deck_reward", "") == id:
			return "Title · "+str(venue_at(game,index+1).name)
	return ""

# Preserve the queued Host fixture and older championship receipts. Careers
# still approaching the new room follow the expanded itinerary normally.
static func migrate_route(game) -> void:
	var run := book(game)
	if int(run.get("route_revision",0)) >= ROUTE_REVISION: return
	var ring := sheets().find_custom(func(row): return row.venue == SCARLET_RING)+1
	if int(run.level) >= ring:
		run.level += 1
		var saved: Dictionary = run.get("match",{})
		var fixture: Dictionary = saved.get("ladder_fixture",{})
		if int(fixture.get("level",0)) == ring and fixture.get("kind", "") != "occult":
			fixture.level = ring+1
			saved.level = ring+1
			if saved.has("title_level"): saved.title_level = ring+1
	var upgrade: Dictionary = run.get("title_upgrade",{})
	if upgrade.get("site", "") == sheet(ring+1).venue: upgrade.level = ring+1
	for id: String in game.profile.colors:
		if int(game.profile.colors[id].get("cleared",0)) >= ring:
			game.profile.get_or_add("earned_achievements",{})["deck/"+id] = true
	run.legacy_red = true
	run.route_revision = ROUTE_REVISION

static func trophy_art(venue: String) -> Texture2D:
	if venue == "asylum": return ASYLUM_TROPHY
	if venue == SCARLET_RING: return load("res://assets/art/scarlet_ring/cup.png")
	var index: int = sheets().find_custom(func(row): return row.venue == venue)
	if index < 0: return null
	if index >= TROPHY_REGIONS.size(): index -= 1
	var trophy := AtlasTexture.new()
	trophy.atlas = TROPHIES
	trophy.region = TROPHY_REGIONS[index]
	trophy.filter_clip = true
	return trophy

static func current(game) -> Dictionary:
	return sheet(book(game).level)

static func asylum() -> Dictionary:
	return DATA.data.asylum

static func asylum_due(game) -> bool:
	var run := book(game)
	return run.level > ASYLUM_AFTER and not run.titles.has("asylum")

static func at_asylum(game) -> bool:
	return fixture_active(game) and game.state.ladder_fixture.get("venue","") == "asylum"

static func at_tide(game) -> bool:
	return fixture_active(game) and game.state.ladder_fixture.kind == "occult"

static func venue_for(game, fixture: Dictionary) -> Dictionary:
	if fixture.get("kind","") == "occult": return TideRoute.SITE
	return ASYLUM_SITE if fixture.get("venue","") == "asylum" else venue_at(game,fixture.level)

static func upcoming(game, extra := false) -> Dictionary:
	return exhibition(game) if extra else next_fixture(game)

static func focus_line(fixture: Dictionary) -> String:
	var focus: Dictionary = HEAT_FOCUS.get(fixture.get("focus",""),{})
	if not focus.is_empty(): return "%s for +%d base." % [focus.trigger,focus.base]
	if fixture.get("kind","") == "boss":
		var kit: String = "hold-the-line" if host_title(fixture) else fixture.get("id","")
		return BossDecks.KITS.get(kit,{}).get("plan","")
	return ""

static func advancement_text(fixture: Dictionary) -> String:
	if fixture.kind == "boss": return "Outright first at Cassino"
	return "Outright first · %d campaign target" % int(fixture.target)

static func focus_bonus(fixture: Dictionary, capture: Dictionary) -> Dictionary:
	match fixture.get("focus",""):
		"hold_build": return HEAT_FOCUS.hold_build if capture.own_build else {}
		"take_build": return HEAT_FOCUS.take_build if capture.rival_build else {}
		"stay_in_time": return HEAT_FOCUS.stay_in_time if capture.streak >= 2 else {}
		"long_run": return HEAT_FOCUS.long_run if capture.streak >= 3 else {}
	return {}

static func host_title(fixture: Dictionary) -> bool:
	return fixture.get("id","") == sheet(sheets().size()).boss.id

static func champion_result(game) -> Dictionary:
	if not complete(game): return {}
	var results: Array = book(game).results
	var titles := results.filter(func(entry):
		return entry.venue == sheet(sheets().size()).venue and entry.kind == "boss" and entry.outcome == "win")
	return titles.back() if not titles.is_empty() else {}

static func champion_headline(game) -> String:
	return game.persona_name()+" wins the Cloverleaf Championship"

static func mark_welcomed(game, site: String) -> Error:
	var welcomed: Dictionary = book(game).welcomed
	if welcomed.has(site): return OK
	welcomed[site] = true
	var error: Error = game.save()
	if error != OK: welcomed.erase(site)
	return error

static func bar_order(game, fixture: Dictionary) -> String:
	return book(game).get("bar_orders",{}).get(fixture.id,"")

static func bar_price(game, drink: Dictionary) -> int:
	return maxi(0,int(drink.cost) - int(Wardrobe.effect(game) == "bar"))

static func bar_budget(game, extra: bool) -> int:
	return int(book(game).credits) - (0 if extra else fee_due(game))

static func following_membership(game) -> Dictionary:
	var run := book(game)
	var level: int = run.level
	if level >= sheets().size(): return {}
	if level == ASYLUM_AFTER and not run.titles.has("asylum"):
		return {"name":ASYLUM_SITE.name,"fee":int(asylum().fee)}
	var next_level := level if asylum_due(game) else level + 1
	var room := sheet(next_level)
	if run.memberships.has(room.venue): return {}
	return {"name":venue_at(game,next_level).name,"fee":int(room.fee)}

static func drink_preparation(fixture: Dictionary, drink: Dictionary, championship_won := false) -> String:
	if is_qualifier(fixture):
		var preparation := DrinkService.qualifier_text(drink)
		var focus: Dictionary = HEAT_FOCUS.get(fixture.get("focus",""),{})
		var effect: String = DrinkService.modifier(drink,true).effect
		if not focus.is_empty() and focus.drink == effect:
			preparation += " Pairs with this heat’s %s bonus." % ("build" if effect == "build" else "capture run")
		return preparation
	if fixture.get("kind") == "boss":
		return "Refreshment during the title match."
	if fixture.kind == "exhibition" and championship_won:
		return DrinkService.qualifier_text(drink,"exhibition")
	match drink.effect:
		"ai_pressure": return "Keeps the target lower when the boss captures marked cards."
		"ai_capture", "ai_build", "ai_memory": return "Changes rival tactics. Useful for competing for Cassino placement."
		"credit": return "Adds to the purse on a qualifying win."
		_: return "Helps reach the campaign target when its capture condition applies."

static func equipment_preparation(game, fixture: Dictionary) -> String:
	if fixture.kind == "boss":
		return "The title goes to outright first in Cassino. Deck artwork stays with you. Preparation bonuses apply at other tables."
	var ordered := bar_order(game,fixture)
	var tips: Array[String] = []
	if not ordered.is_empty():
		var drink: Dictionary = game.drinks.index[ordered]
		tips.append(drink.name+" · "+DrinkService.effect_text(drink,false,is_qualifier(fixture))+" "+drink_preparation(fixture,drink,complete(game)))
	var owned := Collectibles.account(game.profile)
	var item: Dictionary = game.loot.item(owned.equipped)
	if not item.is_empty():
		tips.append(item.name+" · "+Collectibles.effect_text(item,true))
	else:
		var signature := deck_keepsake(game,game.profile.active)
		tips.append("No keepsake equipped." if signature.is_empty() else signature.name+" · "+signature.text)
	tips.append(game.Wardrobe.use_tooltip(game,int(game.apartment().outfit)).replace("\n"," · "))
	if is_qualifier(fixture):
		var themes := Sets.summary(game.profile.active,int(game.apartment().outfit),owned.equipped,ordered)
		if not themes.is_empty(): tips.append(themes)
	var deck: Dictionary = game.color(game.profile.active)
	var modified: Dictionary = game.progress(game.profile.active).equipped
	var upgrades: Array[String] = []
	for id: String in modified.values():
		if upgrades.size() < 3 and deck.variants.has(id):
			upgrades.append(deck.variants[id].name+" · "+deck.variants[id].text)
	tips.append_array(upgrades)
	if modified.size() > upgrades.size(): tips.append("%d more upgraded cards in this deck." % (modified.size()-upgrades.size()))
	return "\n".join(tips)

static func drink_history(game) -> Dictionary:
	var run := book(game)
	return run.get_or_add("drink_history",{"from_start":int(game.drinks.stats(game.profile).get("served",0)) == 0,
		"consumed":DrinkService.Consumption.NONE,"purchases":{},"accept_gifts":false})

static func restore_drink_history(game) -> void:
	if book(game).has("drink_history"): return
	var history := drink_history(game)
	for id: String in book(game).get("bar_orders",{}).values():
		if game.drinks.is_house_drink(id): history.purchases[id] = true
	if complete(game): game.honours.record_sobriety(game)

static func set_complimentary_drinks(game, accept: bool) -> Error:
	if not can_prepare(game): return ERR_UNAVAILABLE
	var history := drink_history(game)
	var previous: bool = history.accept_gifts
	history.accept_gifts = accept
	var error: Error = game.save()
	if error != OK: history.accept_gifts = previous
	return error

static func reserve_drink(game, id: String, extra: bool) -> Error:
	if game.match_save_blocked() or has_saved_fixture(game): return ERR_UNAVAILABLE
	var fixture := upcoming(game,extra)
	if fixture.is_empty(): return ERR_UNAVAILABLE
	var drink: Dictionary = game.drinks.index.get(id,{})
	if not bar_order(game,fixture).is_empty() or drink.is_empty(): return ERR_UNAVAILABLE
	if not game.drinks.available(venue_for(game,fixture).id,drink) or not game.drinks.unlocked(game.profile,drink): return ERR_UNAVAILABLE
	var price := bar_price(game,drink)
	if bar_budget(game,extra) < price: return ERR_UNAVAILABLE
	var run := book(game)
	var orders: Dictionary = run.get_or_add("bar_orders",{})
	var purchases: Dictionary = drink_history(game).purchases
	var first_purchase := price > 0 and not purchases.has(id)
	orders[fixture.id] = id
	if first_purchase: purchases[id] = true
	run.credits -= price
	var error: Error = game.save()
	if error != OK:
		orders.erase(fixture.id)
		if first_purchase: purchases.erase(id)
		run.credits += price
	return error

static func title_count() -> int:
	return sheets().size() + 1

static func title_sheet(index: int) -> Dictionary:
	if index == ASYLUM_AFTER: return {"venue":"asylum","trophy":asylum().trophy}
	return sheet(index + int(index < ASYLUM_AFTER))

static func title_deck(_game, fixture: Dictionary) -> String:
	if fixture.get("kind","") == "occult": return "secret"
	if fixture.get("kind","") != "boss" or fixture.get("venue","") == ASYLUM_SITE.id: return ""
	return sheet(fixture.level).get("deck_reward", "")

static func asylum_prize_id(host: String) -> String:
	return "asylum/GIFTS/"+host

static func asylum_prize(host: String) -> Dictionary:
	var prize: Dictionary = asylum().prizes[host]
	return prize.merged({"id":asylum_prize_id(host),"kind":"capture"})

static func register_asylum_prizes(game) -> void:
	var run := book(game)
	if run.titles.has("asylum"):
		var outfit := int(asylum().attire)
		Wardrobe.grant(game,outfit)
		game.Asylum.restore_ladder_invitation(game)
		for result: Dictionary in run.results:
			if result.venue == "asylum" and result.kind == "boss" and result.outcome == "win":
				result.attire = outfit
		var letter: Dictionary = run.letters.get("asylum",{})
		var award := Wardrobe.name_for(game,outfit)
		if letter.has("text") and award not in letter.text:
			letter.text += " Your clothing prize is %s." % award
	for host: String in game.Asylum.SISTERS:
		var prize := asylum_prize(host)
		# Older ladder careers earned the same IDs under the old prize names.
		if not run.titles.has("asylum"): continue
		var former: String = game.Asylum.GIFTS[host]
		for result: Dictionary in run.results:
			if result.venue == "asylum" and result.get("keepsake","") == former:
				result.keepsake = prize.name
		var letter: Dictionary = run.letters.get("asylum",{})
		if letter.has("text"): letter.text = letter.text.replace(former,prize.name)

static func reserve_asylum_prizes(game) -> void:
	var run := book(game)
	if run.titles.has("asylum"): return
	var refund := 0
	for host: String in game.Asylum.SISTERS:
		var key := asylum_prize_id(host)
		var recalled := (run.get("keepsakes",{}) as Dictionary).erase(key)
		if Collectibles.account(game.profile).owned.erase(key) or recalled: refund += LEGACY_TITLE_BOX_REFUND
		if run.last_box.get("key","") == key: run.last_box = {}
	if refund == 0: return
	run.credits += refund
	run.letters.asylum_refund = {"subject":"Collection counter · Lockbox refund",
		"text":"The Asylum has recalled its prizes for the gallery match. The counter returned %d credits for the pieces you found in lockboxes." % refund}

static func prices() -> Dictionary:
	return DATA.data.box_prices

static func complete(game) -> bool:
	return book(game).level > sheets().size() and not asylum_due(game)

static func save_path(slot: int) -> String:
	return SAVE if slot == 1 else "user://ladder-v02-%d.save" % slot

static func challenge_path(deck: String) -> String:
	return "user://ladder-v02-unmodified-%s.save" % deck

static func fixed_deck(game) -> String:
	return book(game).get("fixed_deck","")

static func saved_run(game, path: String) -> Dictionary:
	var profile: Dictionary = game.profile if game.save_path == path else Storage.new().read(path)
	return profile.get("ladder",{})

static func challenges_unlocked(game) -> bool:
	if not game.account_id.is_empty() and game.honours.career_account().unlocks.has("championship"): return true
	for slot in range(1,4):
		var run := saved_run(game,game.account_path(save_path(slot)))
		if run.get("titles",{}).has("host") and run.get("titles",{}).has("asylum"):
			return true
	return false

static func career_save_paths(game) -> Array:
	var paths: Array = [1,2,3].map(func(slot): return game.account_path(save_path(slot)))
	for deck: Dictionary in game.colors(): paths.append(game.account_path(challenge_path(deck.id)))
	if game.save_path not in paths: paths.append(game.save_path)
	return paths

static func unmodified_clears(game) -> Dictionary:
	if not game.account_id.is_empty(): return game.honours.career_account().clears
	var decks: Array = game.colors().map(func(deck): return deck.id)
	var clears := {}
	for path: String in career_save_paths(game):
		var deck: String = saved_run(game,path).get("unmodified_clear","")
		if deck in decks: clears[deck] = true
	return clears

static func cards_unmodified(game) -> bool:
	for wallet: Dictionary in game.profile.colors.values():
		if not wallet.get("equipped",{}).is_empty() or not wallet.get("deck_changes",{}).get("tiers",{}).is_empty():
			return false
		if wallet.get("act_jokers",{}).values().has("added"): return false
	return true

static func record_unmodified_clear(game) -> void:
	var run := book(game)
	var deck: String = game.state.color
	if run.get("unmodified_deck","") != deck or not cards_unmodified(game): return
	var already_cleared := unmodified_clears(game)
	run.unmodified_clear = deck
	if already_cleared.has(deck): return
	already_cleared[deck] = true
	if game.colors().all(func(entry): return already_cleared.has(entry.id)):
		game.profile.get_or_add("earned_achievements",{})[CLEAN_CIRCUIT] = true

static func idle(game) -> void:
	var run := book(game)
	game.profile.mode = "ladder"
	game.state = {"mode":"ladder","level":mini(int(run.level),sheets().size()),"color":game.profile.active,
		"result":"home","count":1,"players":[],"dealer":0,"turn":0,"last":""}

static func create(game, name: String, portrait: int, accent: int, deck := "") -> Error:
	if active(game): return ERR_ALREADY_EXISTS
	if deck != "" and (game.save_path != game.account_path(challenge_path(deck)) or not challenge_deck_unlocked(game,deck)):
		return ERR_UNAVAILABLE
	var starting_deck := STARTER_DECK if deck.is_empty() else deck
	var before: Dictionary = game.profile.duplicate(true)
	game.profile.merge({"player_name":name.strip_edges(),"registry_portrait":portrait,"accent":accent,"active":starting_deck},true)
	var rng := RandomNumberGenerator.new()
	game.profile.ladder = {"version":VERSION,"route_revision":ROUTE_REVISION,"level":1,"heat":0,"memberships":{},"titles":{},
		"credits":int(DATA.data.starting_credits),"attempt":0,"results":[],"boxes":[],"box_serial":0,
		"box_seed":rng.randi(),"last_box":{},"events":{},"bulletins":[],"letters":{},
		"welcomed":{},"match":{},"wins":0,"losses":0,"draws":0,"forfeits":0,"unmodified_deck":starting_deck,"open_seat":{}}
	if not deck.is_empty(): book(game).fixed_deck = deck
	drink_history(game)
	game.apartment().get_or_add("garments",{})["0"] = true
	migrate_keepsakes(game)
	idle(game)
	var result: Error = game.save()
	if result != OK:
		game.profile = before
		game.state = {}
	return result

static func unlocked(game, id: String) -> bool:
	var fixed := fixed_deck(game)
	if not fixed.is_empty(): return id == fixed and (id != "secret" or secret_unlocked(game))
	return profile_deck_unlocked(game,id)

static func secret_unlocked(game) -> bool:
	if active(game) and TideRoute.defeated(game): return true
	if not game.account_id.is_empty(): return game.honours.career_account().unlocks.has("secret")
	for path: String in career_save_paths(game):
		if saved_run(game,path).get("tide_route",{}).get("ending","") == "morning_count": return true
	return false

static func profile_deck_unlocked(game, id: String) -> bool:
	if id == STARTER_DECK: return true
	if id == "secret": return secret_unlocked(game)
	var account: Dictionary = {} if game.account_id.is_empty() else game.honours.career_account()
	var run: Dictionary = book(game) if active(game) else {}
	if id == "red" and (run.get("legacy_red",false) or account.get("unlocks",{}).has("legacy_red")): return true
	var site := reward_site(id)
	if site.is_empty(): return false
	if run.get("titles",{}).has(site) or account.get("titles",{}).has(site): return true
	if not game.account_id.is_empty(): return false
	for path: String in career_save_paths(game):
		var saved := saved_run(game,path)
		if saved.get("titles",{}).has(site): return true
		if id == "red" and (saved.get("legacy_red",false) or not saved.is_empty() and not saved.has("route_revision")): return true
	return false

static func challenge_deck_unlocked(game, id: String) -> bool:
	return challenges_unlocked(game) and profile_deck_unlocked(game,id)

static func next_fixture(game) -> Dictionary:
	var run := book(game)
	var venue := current(game)
	if asylum_due(game): return gallery_fixture(game,false)
	if complete(game): return exhibition(game)
	var heat: int = run.heat
	var boss: bool = heat >= venue.qualifiers.size()
	var fixture: Dictionary = venue.boss if boss else venue.qualifiers[heat]
	var entry: Dictionary = fixture.merged({"level":int(run.level),"kind":"boss" if boss else "heat","number":heat+1})
	if not boss and run.level > ASYLUM_AFTER:
		var allowance := qualifier_retry_allowance(run.results,entry.id,int(entry.target))
		if allowance > 0:
			entry.retry_allowance = allowance
			entry.target = int(entry.target)-allowance
	return entry

static func qualifier_retry_allowance(results: Array, fixture_id: String, target: int) -> int:
	var missed_targets := 0
	for index in range(results.size()-1,-1,-1):
		var result: Dictionary = results[index]
		if result.get("kind","") == "exhibition": continue
		if result.get("fixture","") != fixture_id or result.get("outcome","") == "win": break
		if result.get("outcome","") == "loss" and result.get("finished_first",false):
			missed_targets += 1
		if missed_targets == 3: return roundi(target*.18)
	return roundi(target*.12) if missed_targets > 0 else 0

static func gallery_fixture(game, replay: bool) -> Dictionary:
	var hosts: Array = game.Asylum.SISTERS.map(func(host): return game.guests.cast[host].name)
	return {"id":"asylum-exhibition" if replay else "asylum-title","kind":"exhibition" if replay else "boss",
		"venue":"asylum","level":ASYLUM_AFTER+1,"opponents":hosts,"target":asylum().target}

static func exhibition(game) -> Dictionary:
	var run := book(game)
	var public_level := int(run.level)
	var next_index := ASYLUM_AFTER if asylum_due(game) else public_level-1+int(public_level > ASYLUM_AFTER)
	for index in range(mini(next_index,title_count())-1,-1,-1):
		var venue := title_sheet(index)
		if not run.titles.has(venue.venue): continue
		if venue.venue == "asylum": return gallery_fixture(game,true)
		var level := index+int(index < ASYLUM_AFTER)
		var fixture: Dictionary = venue.qualifiers[0]
		return fixture.merged({"id":venue.venue+"-exhibition","level":level,"kind":"exhibition","number":1,"focus":"",
			"target":venue.get("exhibition_target",fixture.target),"skills":venue.get("exhibition_skills",fixture.skills)},true)
	return {}

static func win_purse(fixture: Dictionary) -> int:
	var venue := asylum() if fixture.get("venue","") == "asylum" else sheet(fixture.level)
	match fixture.kind:
		"boss": return int(venue.purse)
		"exhibition": return int(venue.shoal_purse)
		_: return int(venue.heat_purse)+int(fixture.number)-1

static func lockbox_offer(fixture: Dictionary) -> String:
	return "Lockbox · Rarity drawn on win" if fixture.kind == "boss" else "Standard lockbox"

static func box_colour(tier: String) -> Color:
	return Collectibles.COLOURS[BOX_TIERS.get(tier,0)]

static func cash_prize(tier: String) -> Dictionary:
	var prize: Dictionary = DATA.data.cash_prizes[tier]
	return {"name":prize.name,"credits":mini(int(prize.credits),int(prices()[tier]))}

static func fee_due(game) -> int:
	if complete(game): return 0
	if asylum_due(game): return 0 if book(game).memberships.has("asylum") else int(asylum().fee)
	var venue := current(game)
	return 0 if book(game).memberships.has(venue.venue) else int(venue.fee)

static func has_saved_fixture(game) -> bool:
	var saved: Dictionary = book(game).match
	return not saved.is_empty() and saved.result.is_empty()

static func resume(game) -> bool:
	if not has_saved_fixture(game): return false
	game.state = book(game).match.duplicate(true)
	return true

static func can_prepare(game) -> bool:
	return not game.match_save_blocked() and not has_saved_fixture(game)

static func select_deck(game, id: String) -> Error:
	if not can_prepare(game) or not title_upgrade(game).is_empty() or not unlocked(game,id): return ERR_UNAVAILABLE
	var old: String = game.profile.active
	game.profile.active = id
	idle(game)
	var result: Error = game.save()
	if result != OK:
		game.profile.active = old
		idle(game)
	return result

static func select_outfit(game, index: int) -> Error:
	if not can_prepare(game): return ERR_UNAVAILABLE
	var home: Dictionary = game.apartment()
	var previous := {"outfit":home.outfit,"pin":home.get("pin",false)}
	if not Wardrobe.wear(game,index): return ERR_UNAVAILABLE
	var error: Error = game.save()
	if error != OK: home.merge(previous,true)
	return error

static func keepsake_name(game) -> String:
	var id: String = Collectibles.account(game.profile).equipped
	if id.is_empty(): return deck_keepsake(game,game.profile.active).get("name","")
	return game.loot.item(id).get("name","")

static func deck_keepsake(game, deck: String) -> Dictionary:
	return DealItems.SIGNATURES.get(deck,{}) if book(game).titles.size() >= 4 else {}

static func migrate_keepsakes(game) -> void:
	var run := book(game)
	var account := Collectibles.account(game.profile)
	register_item_catalogue(game)
	TideRoute.migrate(game)
	register_asylum_prizes(game)
	var pier_finds: Dictionary = game.apartment().get("pier_finds",{})
	for id: String in Fishing.KEEPSAKES:
		if pier_finds.has(id): game.loot.gift(game.profile,Fishing.keepsake(id).id)
	var old: Dictionary = run.get("keepsakes",{})
	for id: String in old:
		if game.loot.item(id).is_empty(): register_earned_keepsake(game,id,old[id])
		game.loot.gift(game.profile,id)
	run.erase("keepsakes")
	for id: String in account.owned:
		if game.loot.item(id).is_empty() and id.begins_with("festival/"):
			register_earned_keepsake(game,id,account.get("legacy_keepsake_names",{}).get(id,"Festival keepsake"))
	for id: String in game.profile.get("festival_legendaries",{}):
		var prize: Dictionary = game.Festivals.keepsake_reward(id)
		if not prize.is_empty(): award_keepsake(game,prize.id,prize.name)
	for id: String in game.apartment().get("festivals",{}):
		if game.apartment().festivals[id].get("midway_paid",false):
			var prize: Dictionary = game.Festivals.keepsake_reward(id.get_slice("/",1),int(id.get_slice("/",2)))
			if not prize.is_empty(): award_keepsake(game,prize.id,prize.name)
	var legacy_names: Dictionary = account.get("legacy_keepsake_names",{})
	for id: String in legacy_names:
		if game.loot.item(id).is_empty(): register_earned_keepsake(game,id,legacy_names[id])
	var displayed: String = run.get("displayed_keepsake","")
	if account.equipped.is_empty() and account.owned.has(displayed): account.equipped = displayed
	run.erase("displayed_keepsake")
	if not account.owned.has(account.equipped): account.equipped = ""
	for box: Dictionary in run.boxes:
		if box.tier == "title": roll_title_box(game,box)

static func register_item_catalogue(game) -> void:
	game.loot.apply_ladder_perks()
	for row: Dictionary in keepsake_catalogue():
		game.loot.register_keepsake(row)
	TideRoute.register_items(game)
	for host: String in game.Asylum.SISTERS:
		game.loot.register_keepsake(asylum_prize(host))
	for id: String in Fishing.KEEPSAKES:
		game.loot.register_keepsake(Fishing.keepsake(id))
	for rod: Dictionary in FishingGear.rods(): game.loot.register_keepsake(rod)

static func register_earned_keepsake(game,id: String,title: String) -> void:
	if id.begins_with("festival/"):
		var year := int(id.get_slice("/",2)) if id.get_slice_count("/") == 3 else -1
		var entry: Dictionary = game.Festivals.keepsake_reward(id.get_slice("/",1),year)
		if not entry.is_empty():
			game.loot.register_keepsake(entry)
			return
	# Saves can contain a one-off reward from an earlier build or an edited catalogue.
	var tier := maxi(0,ItemNames.rarity(title,2))
	game.loot.register_keepsake({"id":id,"name":title,"kind":"capture","tier":tier,"condition":"first",
		"value":[9,13,17,22,28,36][tier],"art":"item_first_round_pass"})
	Collectibles.account(game.profile).get_or_add("legacy_keepsake_names",{})[id] = title

static func award_keepsake(game,id: String,title: String) -> void:
	if game.loot.item(id).is_empty(): register_earned_keepsake(game,id,title)
	game.loot.gift(game.profile,id)

static func select_keepsake(game, id: String) -> Error:
	if not can_prepare(game) or game.loot.item(id).get("kind","") == "fragment": return ERR_UNAVAILABLE
	var account := Collectibles.account(game.profile)
	var previous: String = account.equipped
	if not game.loot.equip(game.profile,id): return ERR_UNAVAILABLE
	var error: Error = game.save()
	if error != OK: account.equipped = previous
	return error

static func title_upgrade(game) -> Dictionary:
	return book(game).get("title_upgrade",{})

static func may_upgrade(game) -> bool:
	return fixed_deck(game).is_empty() and can_prepare(game) and title_upgrade(game).get("deck","") == game.state.get("color","-")

static func title_offer(game) -> Dictionary:
	if not may_upgrade(game): return {}
	var queue: Array = Changes.ledger(game.progress(game.state.color)).queue
	if queue.is_empty() or queue.front().number != title_upgrade(game).offer: return {}
	return Changes.pending(game)

static func can_transmute_at_title(game) -> bool:
	if not may_upgrade(game) or title_upgrade(game).get("transmuted",false): return false
	var wallet: Dictionary = game.progress(game.state.color)
	return wallet.rebinds > 0 and not wallet.equipped.is_empty() and Changes.ledger(wallet).queue.is_empty()

static func open_title_transmutation(game) -> Error:
	if not can_transmute_at_title(game): return ERR_UNAVAILABLE
	var wallet: Dictionary = game.progress(game.state.color)
	var ledger: Dictionary = wallet.deck_changes.duplicate(true)
	var tickets: int = wallet.rebinds
	var offer := Changes.pending(game,true)
	if offer.is_empty(): return ERR_UNAVAILABLE
	var award := title_upgrade(game)
	var previous: int = award.offer
	award.offer = offer.number
	award.transmuted = true
	var error: Error = game.save()
	if error != OK:
		wallet.deck_changes = ledger
		wallet.rebinds = tickets
		award.offer = previous
		award.erase("transmuted")
	return error

static func finish_upgrades(game) -> Error:
	if not may_upgrade(game): return ERR_UNAVAILABLE
	var offer := title_offer(game)
	if not offer.is_empty() and not Changes.pass_offer(game,offer.number): return ERR_CANT_CREATE
	var run := book(game)
	var upgrade: Dictionary = run.title_upgrade
	run.erase("title_upgrade")
	var error: Error = game.save()
	if error != OK: run.title_upgrade = upgrade
	return error

static func select_card_back(game, id: String) -> Error:
	if not can_prepare(game) or (not id.is_empty() and not game.profile.get("festival_legendaries",{}).has(id)):
		return ERR_UNAVAILABLE
	var previous: String = game.profile.get("festival_card_back","")
	game.profile.festival_card_back = id
	var error: Error = game.save()
	if error != OK: game.profile.festival_card_back = previous
	return error

static func enter(game, extra := false) -> Error:
	if game.match_save_blocked(): return ERR_BUSY
	if not title_upgrade(game).is_empty() or game.Asylum.ladder_night_pending(game): return ERR_UNAVAILABLE
	if has_saved_fixture(game):
		resume(game)
		return OK
	var exhibition_match := extra or complete(game)
	var fixture := upcoming(game,extra)
	var due := 0 if exhibition_match else fee_due(game)
	if fixture.is_empty() or int(book(game).credits) < due: return ERR_UNAVAILABLE
	return seat_fixture(game,fixture,due,not exhibition_match)

static func enter_tide(game) -> Error:
	if not can_prepare(game) or not title_upgrade(game).is_empty() or game.Asylum.ladder_night_pending(game) or not TideRoute.can_visit(game) \
			or not TideRoute.offer(game).is_empty() or TideRoute.book(game).has("ending"):
		return ERR_UNAVAILABLE
	return seat_fixture(game,TideRoute.fixture(game),0,false)

static func seat_fixture(game, fixture: Dictionary, due: int, ranked: bool) -> Error:
	var run := book(game)
	var site: String = venue_for(game,fixture).id
	if site == "asylum":
		var host: String = game.Asylum.SISTERS.pick_random()
		fixture.merge(asylum().bosses[host])
		fixture.merge({"host":host,"opponents":[game.guests.cast[host].name],"skills":[fixture.skill]},true)
	var before: Dictionary = game.profile.duplicate(true)
	if ranked:
		if Story.active(game):
			fixture.story_intro = Story.before(game,site,fixture)
		if run.attempt == 0 and run.results.is_empty(): run.get_or_add("unmodified_deck",game.profile.active)
		# An abandoned or lost fixture still counts as using its deck.
		if run.get("unmodified_deck","") != game.profile.active or not cards_unmodified(game):
			run.unmodified_deck = ""
	var ordered := bar_order(game,fixture)
	if not ordered.is_empty(): run.bar_orders.erase(fixture.id)
	run.credits -= due
	if fixture.kind != "occult": run.memberships[site] = true
	run.attempt += 1
	run.welcomed[site] = true
	var error: Error = game.persist_profile()
	if error != OK:
		game.profile = before
		return error
	game.state = {"mode":"ladder","color":game.profile.active,"level":fixture.level,"ladder_fixture":fixture,
		"ladder_attempt":run.attempt,"ladder_bar_order":ordered,
		"ladder_keepsake":keepsake_name(game),
		"sweep_scoring":true,"count":fixture.opponents.size(),"dealer":fixture.opponents.size()}
	if fixture.kind == "boss": game.state.title_level = fixture.level
	game.start_table()
	return OK

static func roster(game) -> Array:
	var fixture: Dictionary = game.state.ladder_fixture
	if at_tide(game):
		return [{"name":TideRoute.OPPONENT,"style":"sweeper","skill":fixture.skills[0],
			"tell":"Favours clean sweeps and the last capture.","dialogue":[]}]
	var result := []
	for index in fixture.opponents.size():
		var actor: String = fixture.opponents[index]
		var character: Dictionary = game.custom_opponent(actor)
		var rival: Dictionary = game.boss_at(fixture.level).duplicate(true) if fixture.kind == "boss" and not at_asylum(game) else character
		if rival.get("name","") != actor: rival.merge(character,true)
		rival.merge({"name":actor,"style":"collector","tell":"Keeps a close count.","dialogue":[]})
		rival.skill = float(fixture.skills[index])
		result.append(rival)
	return result

static func result(game, finished_first: bool, row: Dictionary, forfeited := false) -> void:
	var state: Dictionary = game.state
	if state.has("ladder_result"): return
	if at_tide(game):
		TideRoute.settle(game,row,forfeited)
		return
	var run := book(game)
	var fixture: Dictionary = state.ladder_fixture
	var gallery := at_asylum(game)
	var room := asylum() if gallery else sheet(fixture.level)
	var site: String = game.venue().id
	var title := card_count_title(game)
	var success: bool = not forfeited and finished_first and (title or int(state.score) >= game.target())
	var tied: bool = not finished_first and int(row.place) == 1 and not forfeited
	var credits := 0
	var capture_bonus := 0
	var drink_bonus := 0
	var trophy: String = ""
	var attire := -1
	var prize := ""
	var deck_reward := ""
	var keepsake := ""
	var outcome := "forfeit" if forfeited else "win" if success else "draw" if tied else "loss"
	if not forfeited and fixture.kind != "exhibition":
		credits = int(room.loss_purse)
	if success:
		drink_bonus = int(state.get("drink_purse",0))
		capture_bonus = int(state.get("capture_purse",0))+drink_bonus
		credits = win_purse(fixture)+capture_bonus
		var box := queue_box(game,"standard",game.venue().name+" · "+fixture.kind)
		if fixture.kind == "boss": roll_title_box(game,box)
		else: fill_reward_box(game,box,box_rng(game,int(box.id)))
		prize = box.tier
		var wallet: Dictionary = game.progress(state.color)
		var upgrades: Dictionary = Changes.ledger(wallet,game.color(state.color).variants)
		upgrades.points += int(row.points)
		if fixture.kind == "heat":
			run.heat += 1
		elif fixture.kind == "boss":
			TideRoute.title(game,site)
			if fixed_deck(game).is_empty():
				wallet.rebinds += 1
				if upgrades.queue.is_empty():
					Changes.award(game,game.color(state.color).variants.keys(),game.venue().name+" title")
				run.title_upgrade = {"deck":state.color,"venue":game.venue().name,"site":site,"level":fixture.level,"offer":-1}
			trophy = room.trophy
			attire = int(room.attire)
			Wardrobe.grant(game,attire)
			if gallery:
				var item := asylum_prize(fixture.host)
				keepsake = item.name
				award_keepsake(game,item.id,keepsake)
				game.Asylum.offer_ladder_night(game,fixture.host)
			elif room.has("keepsake_reward"):
				var item: Dictionary = game.loot.item(room.keepsake_reward)
				keepsake = item.name
				award_keepsake(game,item.id,keepsake)
			run.titles[site] = {"name":trophy,"champion":fixture.opponents[0],"points":row.points,"score":state.score,
				"night":game.apartment().night}
			game.profile.get_or_add("earned_achievements",{})["ladder/"+site] = true
			var championship := host_title(fixture)
			deck_reward = title_deck(game,fixture)
			if championship: game.profile.earned_achievements["deck/"+str(state.color)] = true
			run.bulletins.append(TitleReport.file(game,site))
			run.letters[site] = {"subject":"The scorer · "+trophy,
				"text":"Your cup and %s are at the apartment. %s came with the purse." % [Wardrobe.name_for(game,attire),keepsake] if not keepsake.is_empty()
					else "Your cup and %s are at the apartment. The purse is yours." % Wardrobe.name_for(game,attire)}
			if not deck_reward.is_empty() and deck_reward != "secret":
				run.letters[site].text += " The %s deck is available in your loadout." % game.color(deck_reward).name
			if not gallery and not str(room.festival).is_empty() and not run.events.has(room.festival):
				run.events[room.festival] = "offered"
				var event: Dictionary = game.Festivals.catalogue()[room.festival]
				run.bulletins.append({"festival":room.festival,"headline":event.headline,
					"text":event.get("ladder_programme",event.programme),"night":game.apartment().night})
			if not gallery:
				run.heat = 0
				run.level += 1
			if complete(game):
				if championship: run.closing_pending = true
				record_unmodified_clear(game)
				game.honours.record_sobriety(game)
		# Keep existing competitive/achievement records for table items and drinks.
		wallet.best = maxi(int(wallet.best),int(state.score))
		if fixture.kind == "boss" and not gallery: wallet.cleared = maxi(int(wallet.cleared),int(fixture.level))
		if fixture.kind == "boss": game.drinks.stats(game.profile).clears += 1
	run.credits += credits
	run[{"forfeit":"forfeits","win":"wins","draw":"draws","loss":"losses"}[outcome]] += 1
	state.result = "cleared" if success else "lost"
	state.ladder_result = {"attempt":state.ladder_attempt,"venue":site,"label":game.venue().name,"kind":fixture.kind,
		"outcome":outcome,"credits":credits,"capture_bonus":capture_bonus,"drink_bonus":drink_bonus,"trophy":trophy,"attire":attire,"lockbox":prize,
		"keepsake":keepsake,"deck_reward":deck_reward,"best":row.points,"target":game.target(),"pressure":int(state.get("boss_pressure",0)),
		"score":state.score,"place":row.place,"finished_first":finished_first,"fixture":fixture.id,
		"card_count_title":title}
	if Story.active(game): state.ladder_result.opponents = fixture.opponents.duplicate()
	if host_title(fixture):
		state.ladder_result.runner = state.standings[1].points if success else -1
	Story.heard_intro(game,fixture)
	if success: Story.record_win(game,site,fixture,state.ladder_result)
	if success and fixture.kind == "boss" and not title_upgrade(game).is_empty():
		run.title_upgrade.offer = Changes.pending(game).get("number",-1)
	run.results.append(state.ladder_result.duplicate(true))
	if fixture.kind != "exhibition": game.apartment().night += 1

static func queue_box(game, tier: String, source: String) -> Dictionary:
	var run := book(game)
	run.box_serial += 1
	var box := {"id":run.box_serial,"tier":tier,"source":source}
	run.boxes.append(box)
	return box

static func reserved_box_items(game) -> Dictionary:
	var reserved := {}
	for box: Dictionary in book(game).boxes:
		if box.has("item"): reserved[box.item] = true
	return reserved

static func lockbox_items(game) -> Array:
	var items: Array = game.loot.catalog + keepsake_catalogue().map(func(row): return game.loot.item(row.id))
	for entry: Dictionary in TideRoute.pieces():
		if entry.source == "box": items.append(game.loot.item(entry.id))
	return items

static func available_box_items(game, tier: String) -> Array:
	var minimum: int = BOX_TIERS.get(tier,Collectibles.NAMES.size())
	var owned: Dictionary = Collectibles.account(game.profile).owned
	var reserved := reserved_box_items(game)
	var previously_found: Array = TideRoute.book(game).get("finds",[])
	return lockbox_items(game).filter(func(item):
		return int(item.tier) >= minimum and not owned.has(item.id) and not reserved.has(item.id) and not item.id in previously_found)

static func pick_box_item(items: Array, rng: RandomNumberGenerator) -> String:
	var rarities: Array = items.map(func(item): return int(item.tier))
	var weights := PackedFloat32Array(Collectibles.ODDS.duplicate())
	for rarity in weights.size():
		if rarity not in rarities: weights[rarity] = 0
	var rarity := rng.rand_weighted(weights)
	var pool := items.filter(func(item): return int(item.tier) == rarity)
	return pool[rng.randi_range(0,pool.size()-1)].id

static func roll_title_box(game, box: Dictionary) -> void:
	roll_reward_box(game,box,DATA.data.title_box_weights)

static func queue_fishing_box(game, rarity_bonus := 0) -> Dictionary:
	var box := queue_box(game,"standard","Sunset Pier")
	var weights: Dictionary = DATA.data.fishing_box_weights.duplicate()
	if rarity_bonus > 0:
		for rank: String in weights:
			weights[rank] *= FishingGear.rarity_factor(BOX_TIERS[rank]-1,rarity_bonus)
	roll_reward_box(game,box,weights)
	return box

static func roll_reward_box(game, box: Dictionary, weights_by_tier: Dictionary) -> void:
	var rng := box_rng(game,int(box.id))
	var ranks: Array = BOX_TIERS.keys()
	var weights := PackedFloat32Array(ranks.map(func(rank): return weights_by_tier[rank]))
	box.tier = ranks[rng.rand_weighted(weights)]
	fill_reward_box(game,box,rng)

static func fill_reward_box(game, box: Dictionary, rng: RandomNumberGenerator) -> void:
	if rng.randi_range(1,3) <= 2:
		var prize := cash_prize(box.tier)
		box.credits = int(prize.credits)
		box.cash_name = prize.name
		return
	fill_box_item(game,box,rng)

static func fill_box_item(game, box: Dictionary, rng: RandomNumberGenerator) -> void:
	var items := available_box_items(game,box.tier)
	if box.tier == "standard":
		var garments := available_box_attire(game)
		if not garments.is_empty():
			var config: Dictionary = DATA.data.box_contents.standard
			var weights := PackedFloat32Array([config.keepsake if not items.is_empty() else 0,config.attire])
			if rng.rand_weighted(weights) == 1:
				box.attire = garments[rng.randi_range(0,garments.size()-1)]
				return
	if items.is_empty():
		# A reward box still pays its rarity when all qualifying items are owned or reserved.
		items = lockbox_items(game).filter(func(item):
			return int(item.tier) >= BOX_TIERS[box.tier] and item.kind != "fragment")
		var owned: Dictionary = Collectibles.account(game.profile).owned
		var duplicates := items.filter(func(item): return owned.has(item.id))
		if not duplicates.is_empty(): items = duplicates
	box.item = pick_box_item(items,rng)

static func box_rng(game, id: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(book(game).box_seed) ^ (id * 7919)
	return rng

static func box_in_stock(game, tier: String) -> bool:
	return not available_box_items(game,tier).is_empty() or (tier == "standard" and not available_box_attire(game).is_empty())

static func buy_box(game, tier: String) -> Error:
	var cost := int(prices().get(tier,-1))
	if cost < 0 or int(book(game).credits) < cost or not can_prepare(game): return ERR_UNAVAILABLE
	if not box_in_stock(game,tier): return ERR_UNAVAILABLE
	var before: Dictionary = game.profile.duplicate(true)
	book(game).credits -= cost
	var box := queue_box(game,tier,"Apartment shop")
	fill_reward_box(game,box,box_rng(game,int(box.id)))
	var error: Error = game.save()
	if error != OK: game.profile = before
	return error

static func fishing_gear_in_stock(game, tier: int) -> bool:
	return active(game) and tier >= 0 and tier < FishingGear.SETS.size() and \
		(tier != FishingGear.LEGENDARY or book(game).titles.has("scarlet_ring"))

static func buy_fishing_gear(game, tier: int, is_rod: bool) -> Error:
	if not fishing_gear_in_stock(game,tier) or not can_prepare(game):
		return ERR_UNAVAILABLE
	var offer: Dictionary = FishingGear.SETS[tier]
	var outfit := FishingGear.FIRST_OUTFIT+tier
	var account := Collectibles.account(game.profile)
	var owned: bool = account.owned.has(offer.rod_id) if is_rod else Wardrobe.owned(game,outfit)
	var price := int(offer.rod_cost if is_rod else offer.attire_cost)
	if owned or int(book(game).credits) < price: return ERR_UNAVAILABLE
	var before: Dictionary = game.profile.duplicate(true)
	if is_rod:
		game.loot.register_keepsake(FishingGear.rod(tier))
		if not game.loot.gift(game.profile,offer.rod_id): return ERR_UNAVAILABLE
	else: Wardrobe.grant(game,outfit)
	book(game).credits -= price
	var error: Error = game.save()
	if error != OK: game.profile = before
	return error

static func open_box(game, id: int) -> Error:
	var run := book(game)
	var index: int = run.boxes.find_custom(func(box): return int(box.id) == id)
	if index < 0 or not can_prepare(game): return ERR_UNAVAILABLE
	var before: Dictionary = game.profile.duplicate(true)
	var box: Dictionary = run.boxes.pop_at(index)
	# Earlier qualifier wins recorded the box but drew its prize on opening.
	if not box.has("item") and not box.has("attire") and not box.has("credits"):
		fill_reward_box(game,box,box_rng(game,id))
	if box.has("item"):
		# The 100th-cast reward may arrive before an older reserved fragment is opened.
		if box.item == TideRoute.PIER_PIECE and TideRoute.has_found(game,TideRoute.PIER_PIECE):
			box.tier = "legendary"
			fill_box_item(game,box,box_rng(game,id))
		var item: Dictionary = game.loot.item(box.item)
		if item.is_empty():
			game.profile = before
			return ERR_INVALID_DATA
		if item.kind == "fragment": TideRoute.award(game,item.id)
		else:
			var owned: Dictionary = Collectibles.account(game.profile).owned
			owned[item.id] = int(owned.get(item.id,0)) + 1
		run.last_box = {"name":item.name,"key":item.id,"type":"item"}
	elif box.has("attire"):
		Wardrobe.grant(game,int(box.attire))
		run.last_box = {"name":Wardrobe.name_for(game,int(box.attire)),"key":str(box.attire),"type":"attire"}
	else:
		var credits := mini(int(box.credits),int(prices()[box.tier]))
		run.credits += credits
		run.last_box = {"name":box.get("cash_name","Five credits"),"type":"credits","credits":credits}
		if box.has("cash_name"): run.last_box.tier = box.tier
	run.last_box.id = id
	var error: Error = game.save()
	if error != OK: game.profile = before
	return error

static func available_box_attire(game) -> Array[int]:
	var reserved := sheets().map(func(row): return int(row.attire))
	reserved.append(int(asylum().attire))
	reserved.append(Wardrobe.CULTIST_ROBES)
	for box: Dictionary in book(game).boxes:
		if box.has("attire"): reserved.append(int(box.attire))
	var available: Array[int] = []
	for index in range(1,game.Festivals.FIRST_GARMENT):
		if index not in reserved and not Wardrobe.owned(game,index): available.append(index)
	return available

static func keepsake_catalogue() -> Array:
	return preload("res://data/ladder_keepsakes.json").data

static func festival_year(game, id: String) -> int:
	# Older careers filed this festival under a calendar edition. Keep that save key.
	return int(book(game).get("festival_years",{}).get(id,1928))

static func festival_closing_venue(game,id: String) -> Dictionary:
	var level := sheets().find_custom(func(row): return row.festival == id) + 1
	if level == 0 or level == sheets().size(): return {}
	return ASYLUM_SITE if level == ASYLUM_AFTER else game.venue_at(level+1)

static func festival_available(game,id: String) -> bool:
	if not book(game).events.get(id,"") in ["offered","accepted","finished"]: return false
	var closing := festival_closing_venue(game,id)
	return not closing.is_empty() and not book(game).titles.has(closing.id)

static func available_festival(game) -> String:
	for id: String in book(game).events:
		if festival_available(game,id): return id
	return ""
