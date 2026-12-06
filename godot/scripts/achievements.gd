extends RefCounted

const Rules = preload("res://scripts/rules.gd")
const CaptureMeter = preload("res://scripts/capture_meter.gd")
const CareerStorage = preload("res://scripts/career_storage.gd")
const Players = preload("res://scripts/player_profiles.gd")
const FishingGear = preload("res://scripts/fishing_gear.gd")
const CAREER_ACCOUNT_PATH := Players.LEDGER
const TABLE_RECORDS := ["standard_capture","standard_hand","standard_deal","standard_finish"]
const COMPLETION_ACHIEVEMENTS := ["tournament","moby","all_loot","orange_card","first_puzzle",
	"all_puzzles","unmodified_circuit"]
const COMPLETION_GROUPS := ["ladder","festival","drink","career","deck","fishing_set"]
const DRINK_AWARD_DESCRIPTIONS := {
	"captures":"Make %d captures.", "sweeps":"Make %d sweeps.", "clears":"Win %d venue titles.",
	"faces":"Make %d captures with court cards.", "cassinos":"Capture Big or Little Cassino %d times.",
	"builds":"Make %d builds.", "streak":"Make %d captures in a run without trailing.", "served":"Receive %d servings at the table.",
	"bosses":"Beat %d venue champion.", "venues":"Play at %d venues.", "best_capture":"Score %d campaign points in one capture.",
}
var account_id := ""
const CAPTURE_MAX := 8 # Four aces, both Cassinos and one credited sweep.
const HAND_MAX := 11 # The same seven card points and four credited sweeps.
const MAX_DEAL_SWEEPS := 24 # A player gets 24 turns heads-up.
const DEAL_MAX := 11 + MAX_DEAL_SWEEPS
const FINISH_MAX := 20 + DEAL_MAX # Before anyone crosses the 21-point target.
const CAREER_ACHIEVEMENTS := {
	"career/stone_sober":["Stone Sober","Win the final title without drinking alcohol."],
	"career/dry":["Dry","Win the final title without drinking any beverage."],
	"career/connoisseur":["Connoisseur","Purchase every drink on the circuit’s bar menus."],
	"career/festival_goer":["Festival Goer","Visit all nine festivals across your careers."],
	"career/festival_veteran":["Festival Veteran","Win the championship prize at all nine festivals across your careers."],
}

# Stable IDs survive deck restarts and changing playable characters within a slot.
const MILESTONES = {
	"standard_capture":["All on the cloth","Take all four aces, Big Cassino and Little Cassino in a single sweep under standard rules."],
	"standard_hand":["Four clean turns","Score 11 from the cards and sweeps in one four-card hand under standard rules."],
	"standard_deal":["The perfect deal","Take all 11 base points and 24 sweeps in a standard heads-up deal."],
	"standard_finish":["The fifty-five club","Start a deal on 20 and finish on 55 in a standard heads-up race to 21 scored at deal end."],
	"third_key":["The third key","Take your share of the Asylum and move upstairs."],
	"career/vampire":["Vampire","Stay the night at the Asylum and awaken with Vampire Sight."],
	"career/tide_champion":["The morning count","Win the match at the Tide Observatory."],
	"moby":["The white sounder","Land Moby at Sunset Pier."],
	"tournament":["Tournament winner","Win a tournament outright."],
	"first_puzzle":["Problem solver","Solve a campaign puzzle."],
	"all_puzzles":["Fifty problems","Solve the entire campaign puzzle archive."],
	"all_loot":["Complete cabinet","Discover every standard collectible."],
	"unmodified_circuit":["The Unmarked Deck","Win every campaign title with each deck in a separate career, without upgrading any cards."],
	"orange_card":["Orange foil","Permanently raise one card to orange."],
	"cast":["The whole company","Unlock every playable character."],
	"egg":["The tide clock","Assemble the Fabergé egg."],
	"robes":["The keeper’s hem","Finish the Observatory fitting."],
	"Daybreak":["Daybreak","Reach the morning edition at the Observatory."],
	"Drowned":["The flooded edition","See the other Observatory outcome."],
	"publish":["In print","Publish the findings."],
	"sign":["The ninth seat","Sign the retainer."],
	"leave":["The second key","Walk away from the Arrangement."],
	"witness":["Strike the claim","Secure the witness ruling."],
	"guest_circle":["After closing","Win against all four visiting guests."],
	"private_all":["Every private table","Win the seven district finals and five local finals."],
	"perspectives":["Other hands","File all three perspective accounts."]
}

# Standard career editions may affect the contract, which is scored separately.
# Extra physical cards or changes to the actual Cassino scoring invalidate these records.
static func standard_rules(state: Dictionary) -> bool:
	var house: Dictionary = state.get("house",{})
	if not state.get("sweep_scoring",false) or house.get("scoring","classic") != "classic" or house.get("courts",0) != 0:
		return false
	if house.get("high_ace",false) or house.get("short_deck",false) or house.get("draw",false) or house.get("hand_size",4) != 4:
		return false
	if state.has("custom_pack") or house.get("campaign_deck","") != "" or state.get("color","") == "secret":
		return false
	if state.has("stock_jokers") or house.has("joker_count"):
		return int(state.get("stock_jokers",0)) == 0 and int(house.get("joker_count",0)) == 0
	# A pre-record career save could include jokers without a house dictionary.
	var stock: Array = state.get("deck",[]) + Rules.cards_in(state.get("table",[]))
	for seat in state.get("players",[]):
		stock.append_array(seat.get("hand",[]))
		stock.append_array(seat.get("pile",[]))
	return not stock.any(func(card): return card.has("joker"))

func capture_played(game, seat: Dictionary, cards: Array, swept: bool) -> void:
	var house: Dictionary = game.state.get("house",{})
	if house.get("draw",false): return
	var mode: String = house.get("scoring","classic")
	var points := CaptureMeter.captured_points(cards,seat.pile,mode) + int(swept)
	seat.standard_hand_points = int(seat.get("standard_hand_points",0)) + points
	if seat.seat != 0 or (points != CAPTURE_MAX and seat.standard_hand_points != HAND_MAX): return
	if game.state.get("practice",false) or game.friendly_match() or cards.any(func(card): return card.has("joker")) or not standard_rules(game.state): return
	var earned: Dictionary = game.profile.get_or_add("earned_achievements",{})
	if points == CAPTURE_MAX: earned.standard_capture = true
	if seat.standard_hand_points == HAND_MAX: earned.standard_hand = true
	game.save_live_achievements()

func deal_scored(game, human: Dictionary) -> void:
	if human.sweeps != MAX_DEAL_SWEEPS or game.state.players.size() != 2: return
	if game.state.get("practice",false) or game.friendly_match() or not standard_rules(game.state): return
	var parts: Dictionary = human.score_parts
	if parts.specials != 7 or parts.cards != 3 or parts.spades != 1 or parts.sweeps != MAX_DEAL_SWEEPS: return
	var earned: Dictionary = game.profile.get_or_add("earned_achievements",{})
	earned.standard_deal = true
	if game.is_classic() and game.target_race() and not game.live_scoring() and game.state.goal == 21:
		var opening_totals: Array = game.state.totals
		if opening_totals[0] == 20 and opening_totals.max() < 21 and opening_totals[0] + human.points == FINISH_MAX:
			earned.standard_finish = true
	game.save_live_achievements()

func catalogue(game) -> Dictionary:
	var rows := MILESTONES.duplicate()
	rows.merge(CAREER_ACHIEVEMENTS)
	var ladder: bool = game.Ladder.active(game) or not game.account_id.is_empty()
	if ladder:
		var count: int = preload("res://scripts/score_puzzle.gd").catalogue.size()
		rows.all_puzzles = ["The full Puzzle Book","Solve all %d Cassino puzzles in the campaign." % count]
	for tier in FishingGear.SETS.size():
		rows[FishingGear.achievement_id(tier)] = [FishingGear.SETS[tier].achievement_title,
			"Collect the attire and rod from the %s fishing set." % FishingGear.RARITY_NAMES[tier]]
	for index in game.Ladder.sheets().size():
		var sheet: Dictionary = game.Ladder.sheet(index+1)
		rows["ladder/"+str(sheet.venue)] = [sheet.trophy,"Win the title at "+str(game.Ladder.venue_at(game,index+1).name)+"."]
	rows["ladder/asylum"] = [game.Ladder.asylum().trophy,"Win the gallery match at the Asylum."]
	for id: String in game.Festivals.catalogue():
		var event: Dictionary = game.Festivals.catalogue()[id]
		var name: String = event.name
		rows[game.Festivals.key(id,0)+"/programme"] = [name+" · In the programme","Take part in a festival activity."]
		rows[game.Festivals.key(id,0)+"/activity"] = [name+" · Programme prize" if ladder else event.game,"Earn the souvenir at "+name+"."]
		rows[game.Festivals.key(id,0)+"/winner"] = [event.competition+" winner","Win the featured Cassino competition at "+name+"."]
	for id in game.drinks.content.achievements:
		var a: Array = game.drinks.content.achievements[id]
		var description: String = DRINK_AWARD_DESCRIPTIONS.get(a[1],"")
		rows["drink/"+id] = [a[0],description % a[2] if not description.is_empty() else "Reach %d %s." % [a[2],str(a[1]).replace("_"," ")]]
	for id in game.backstories.content.origins:
		var origin: Dictionary = game.backstories.content.origins[id]
		rows["origin/"+id] = [origin.relic,"Finish the public circuit with the "+str(origin.name)+" backstory."]
	for deck in game.colors():
		var text := "Win the Host’s title with the %s deck." % deck.name
		if not ladder and game.account_id.is_empty():
			text = "Finish the optional Daybreak victory lap." if deck.id == "secret" else "Clear twelve public tables with the "+str(deck.name)+" deck."
		rows["deck/"+str(deck.id)] = [deck.name+" champion",text]
	if not game.account_id.is_empty():
		rows.all_loot = ["Complete cabinet","Discover every ordinary lockbox keepsake across your careers."]
	for i in game.Circuit.ROOMS.size():
		var name: String = game.Circuit.ROOMS[i][0]
		rows["district/"+str(i)] = [name,"Win the private final at "+name+"."]
	for key in game.Circuit.ANNEXES:
		var name: String = game.Circuit.ANNEXES[key][0]
		rows["annex/"+key] = [name,"Win the local final at "+name+"."]
	for id in game.guests.cast:
		var guest: Dictionary = game.guests.cast[id]
		rows["guest/"+id] = [guest.name+"’s calling card","Win a heads-up deal against "+str(guest.name)+"."]
	return rows

static func counts_towards_completion(id: String) -> bool:
	return id in COMPLETION_ACHIEVEMENTS or id.get_slice("/",0) in COMPLETION_GROUPS

func record_sobriety(game) -> void:
	var history: Dictionary = game.Ladder.drink_history(game)
	if not history.from_start: return
	var earned: Dictionary = game.profile.get_or_add("earned_achievements",{})
	if int(history.consumed) < DrinkService.Consumption.ALCOHOLIC: earned["career/stone_sober"] = true
	if int(history.consumed) == DrinkService.Consumption.NONE: earned["career/dry"] = true

func career_account() -> Dictionary:
	var account := {"purchases":{},"visits":{},"prizes":{},"sobriety":{},"milestones":{},
		"earned":{},"titles":{},"clears":{},"items":{},"attire":{},"fish":{},"puzzles":{},"unlocks":{}}
	var file := FileAccess.open(Players.path(account_id,CAREER_ACCOUNT_PATH),FileAccess.READ)
	if file:
		var saved = file.get_var()
		if saved is Dictionary:
			for key: String in account:
				if saved.get(key) is Dictionary: account[key] = saved[key]
	return account

func merge_career_record(game, account: Dictionary, profile: Dictionary) -> void:
	account.earned.merge(profile.get("earned_achievements",{}))
	for id: String in profile.get("score_puzzles",{}):
		if profile.score_puzzles[id].get("solved",false): account.puzzles[id] = true
	var run: Dictionary = profile.get("ladder",{})
	if run.get("version",0) != game.Ladder.VERSION: return
	account.titles.merge(run.get("titles",{}))
	var deck: String = run.get("unmodified_clear","")
	if not deck.is_empty(): account.clears[deck] = true
	if run.get("legacy_red",false) or not run.has("route_revision"): account.unlocks.legacy_red = true
	if run.get("titles",{}).has("host") and run.titles.has("asylum"):
		account.unlocks.championship = true
	var tide: Dictionary = run.get("tide_route",{})
	if tide.get("ending","") == "morning_count": account.unlocks.secret = true
	for id: String in profile.get("collectibles",{}).get("owned",{}):
		record_item(game,account,id)
	for id: String in tide.get("finds",[]):
		record_item(game,account,id)
	account.purchases.merge(run.get("drink_history",{}).get("purchases",{}))
	for id: String in run.get("bar_orders",{}).values():
		if game.drinks.is_house_drink(id): account.purchases[id] = true
	var events: Dictionary = game.Festivals.catalogue()
	for home: Dictionary in profile.get("apartments",{}).values():
		account.attire.merge(home.get("garments",{}))
		for species: String in home.get("pier_creel",{}):
			account.fish[species] = maxi(int(account.fish.get(species,0)),int(home.pier_creel[species].get("best",0)))
		for address: String in home.get("festivals",{}):
			var edition: Dictionary = home.festivals[address]
			var id := address.get_slice("/",1)
			if events.has(id) and (edition.has("visited") or edition.has("attended")): account.visits[id] = true
	for id: String in profile.get("festival_legendaries",{}):
		if events.has(id): account.prizes[id] = true
	var earned: Dictionary = profile.get("earned_achievements",{})
	for id in ["career/dry","career/stone_sober"]:
		if earned.has(id): account.sobriety[id] = true
	if earned.has("career/vampire"): account.milestones["career/vampire"] = true

func record_item(game, account: Dictionary, id: String) -> void:
	var item: Dictionary = game.loot.item(id)
	if not item.is_empty(): account.items[id] = {"name":item.name,"tier":item.tier}
	elif not account.items.has(id): account.items[id] = {}

func sync_career_account(game, profile: Dictionary) -> Error:
	var account := career_account()
	var previous := account.duplicate(true)
	merge_career_record(game,account,profile)
	if account != previous: return game.storage.atomic_write(Players.path(account_id,CAREER_ACCOUNT_PATH),account)
	return OK

func sync_earned(game, earned: Dictionary) -> Error:
	var account := career_account()
	var previous: int = account.earned.size()
	account.earned.merge(earned)
	if previous == account.earned.size(): return OK
	return game.storage.atomic_write(Players.path(account_id,CAREER_ACCOUNT_PATH),account)

func recover_career_account(game) -> Dictionary:
	var account := career_account()
	var previous := account.duplicate(true)
	for path: String in game.Ladder.career_save_paths(game):
		merge_career_record(game,account,CareerStorage.new().read(path))
	if not account_id.is_empty():
		merge_career_record(game,account,CareerStorage.new().read(Players.path(account_id,Players.QUICK)))
	if account != previous: game.storage.atomic_write(Players.path(account_id,CAREER_ACCOUNT_PATH),account)
	return account

func career_counts(game, account: Dictionary) -> Dictionary:
	var drinks: Array = game.drinks.content.drinks
	var events: Dictionary = game.Festivals.catalogue()
	return {
		"career/connoisseur":[drinks.filter(func(drink): return account.purchases.has(drink.id)).size(),drinks.size()],
		"career/festival_goer":[events.keys().filter(func(id): return account.visits.has(id)).size(),events.size()],
		"career/festival_veteran":[events.keys().filter(func(id): return account.prizes.has(id)).size(),events.size()],
	}

func account_awards(game, account: Dictionary) -> Dictionary:
	var earned: Dictionary = account.earned.merged(account.sobriety).merged(account.milestones)
	var progress := career_counts(game,account)
	for id: String in progress:
		if progress[id][1] > 0 and progress[id][0] == progress[id][1]: earned[id] = true
	for tier in FishingGear.SETS.size():
		if account.items.has(FishingGear.SETS[tier].rod_id) and account.attire.has(str(FishingGear.FIRST_OUTFIT+tier)):
			earned[FishingGear.achievement_id(tier)] = true
	if not account_id.is_empty():
		if account.unlocks.has("secret"): earned["career/tide_champion"] = true
		var puzzles: Array = preload("res://scripts/score_puzzle.gd").catalogue
		if puzzles.all(func(puzzle): return account.puzzles.has(puzzle.id)): earned.all_puzzles = true
		if game.colors().all(func(deck): return account.clears.has(deck.id)): earned[game.Ladder.CLEAN_CIRCUIT] = true
		if account.items.size() >= game.loot.catalog.size() + game.Ladder.keepsake_catalogue().size():
			if game.loot.catalog.all(func(item): return account.items.has(item.id)) and game.Ladder.keepsake_catalogue().all(func(item): return account.items.has(item.id)):
				earned.all_loot = true
	return earned

func collect(game, include_archived := false) -> void:
	var profile: Dictionary = game.profile
	var earned: Dictionary = profile.get_or_add("earned_achievements",{})
	if game.Ladder.active(game) and game.Asylum.turned(game): earned["career/vampire"] = true
	record_drink_awards(game,profile)
	for id in profile.get("origin_honours",{}): earned["origin/"+id] = true
	var personas: Dictionary = profile.get("personas",{})
	if personas.get("unlocked",{}).size() >= game.personas.entries.size(): earned.cast = true
	if profile.get("tournament_record",{}).get("wins",0) > 0: earned.tournament = true
	if account_id.is_empty() and not earned.has("all_loot") and profile.get("collectibles",{}).get("owned",{}).size() >= game.loot.catalog.size() and game.loot.discovered(profile) == game.loot.catalog.size():
		earned.all_loot = true
	var solved: int = profile.get("score_puzzles",{}).values().filter(func(v): return v.get("solved",false)).size()
	if solved > 0: earned.first_puzzle = true
	if solved >= preload("res://scripts/score_puzzle.gd").catalogue.size(): earned.all_puzzles = true
	for id in profile.get("guest_purses",{}): earned["guest/"+id] = true
	for home: Dictionary in profile.get("apartments",{}).values():
		if game.Asylum.household_turned(home): earned.third_key = true
		for guest in home.get("engagements",{}).get("wins",{}):
			if game.guests.cast.has(guest): earned["guest/"+guest] = true
		if home.get("moby_landings",0) > 0: earned.moby = true
		var tide: Dictionary = home.get("tide_clock",{})
		if tide.get("egg",false): earned.egg = true
		if tide.get("vestments",0) == 2: earned.robes = true
		for ending in ["Drowned","Daybreak"]:
			if tide.get("outcomes",{}).has(ending) or tide.get("fate","") == ending: earned[ending] = true
	if game.guests.cast.keys().all(func(id): return earned.has("guest/"+id)): earned.guest_circle = true
	record_colors(earned,profile.colors,not game.Ladder.active(game))
	if include_archived:
		for run in personas.get("runs",{}).values(): record_colors(earned,run.colors)
	if game.Circuit.ANNEXES.keys().all(func(key): return earned.has("annex/"+key)) and range(game.Circuit.ROOMS.size()).all(func(i): return earned.has("district/"+str(i))):
		earned.private_all = true

func record_drink_awards(game, source: Dictionary) -> void:
	var earned: Dictionary = game.profile.get_or_add("earned_achievements",{})
	for id: String in game.drinks.content.achievements:
		var key := "drink/"+id
		if earned.has(key): continue
		var award: Array = game.drinks.content.achievements[id]
		if game.drinks.achievement_progress(source,award[1]) >= award[2]: earned[key] = true

func record_colors(earned: Dictionary, colors: Dictionary, public_titles := true) -> void:
	for id in colors:
		var wallet: Dictionary = colors[id]
		if public_titles and wallet.get("cleared",0) >= 12: earned["deck/"+id] = true
		if wallet.get("deck_changes",{}).get("tiers",{}).values().has(5): earned.orange_card = true
		var file: Dictionary = wallet.get("circuit_file",{})
		for ending in ["publish","sign","leave","witness"]:
			if file.get("endings",{}).has(ending) or wallet.get("flood_inquiry",{}).get("12","") == ending: earned[ending] = true
		if file.get("perspectives",{}).size() >= 3: earned.perspectives = true
		for index in file.get("rooms",{}):
			var room: Dictionary = file.rooms[index]
			if room.get("wins",0) > 0: earned["district/"+str(index)] = true
			for key in room.get("annexes",{}): earned["annex/"+key] = true
