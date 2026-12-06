extends RefCounted

const Gear = preload("res://scripts/fishing_gear.gd")
const ZONES := ["Pilings","Channel","Sandy bottom"]
const RARITY := ["Common","Uncommon","Scarce","Rare","Exceptional"]
const WEIGHTS := [16,9,5,3,2]
# Name, rarity, preferred water, minimum and maximum journal length (cm).
const SPECIES := [
	["Atlantic mackerel",0,1,19,46],["Atlantic herring",0,1,15,36],["European sprat",0,1,8,16],
	["Whiting",0,2,18,55],["Common dab",0,2,14,38],["European flounder",0,2,16,48],
	["Pouting",0,0,12,35],["Sand smelt",0,0,8,18],["Sand goby",0,0,4,9],
	["Pollack",1,0,22,88],["Coalfish",1,1,24,96],["Atlantic cod",1,2,25,110],
	["European plaice",1,2,19,63],["Ballan wrasse",1,0,18,54],["European sea bass",1,1,26,84],
	["Thicklip grey mullet",1,0,24,66],["Red gurnard",2,2,20,53],["Garfish",2,1,35,81],
	["Atlantic horse mackerel",1,1,15,44],["Black seabream",2,0,19,48],["Haddock",2,2,24,67],
	["Common sole",2,2,17,54],["Five-bearded rockling",2,0,12,28],["Sea trout",3,1,25,73],
	["European conger",3,0,48,166],["Thornback ray",3,2,35,99],["Turbot",3,2,27,80],
	["John Dory",4,1,24,61],["Anglerfish",4,2,35,105],["Atlantic halibut",4,2,50,123]
]

const BAITS := ["Ragworm","Silver spoon","Mussel"]
# Preferred offering, in plate order. Every fish will still take every offering.
const TAKES := [1,1,1,0,0,0,2,1,0,1,1,2,0,2,1,0,2,1,1,2,0,0,0,1,2,2,1,1,2,1]
const FIELD_NOTES := [
	"Wavy stripes break up a green back. When a shoal turns together, the water flashes like hammered tin.",
	"Loose silver scales cling to your sleeve long after the fish has slipped away.",
	"A whole shoal can change direction beneath a single mooring rope.",
	"The pale flanks almost disappear against the sand as you lower it back.",
	"One of the menders calls this the harbour plate. It settles flat before your sleeve is dry.",
	"Watch the outline after release. A little flutter of sand is often the last you see.",
	"Under the pier the little school hangs quite still, each fish facing into the stream.",
	"Hold it sideways to the sunset and a fine bright stripe runs the length of its body.",
	"Two dark eyes keep watch over the sand. A footprint in the shallows is almost deep enough to hide it.",
	"The lower jaw juts out like a stubborn lip. It vanishes neatly into the shadow of the piles.",
	"The pale line down its dark flank catches the light as it rolls away.",
	"The single whisker under the chin brushes your wet palm.",
	"Rust-orange spots stand out on the dark side, like little dabs from a signwriter’s brush.",
	"A patchwork of green and russet looks quite at home amongst the weed.",
	"A silver shoulder breaks the surface before the fish turns for deeper water.",
	"From above you can see the thick lip working at the green fringe on the timber.",
	"The broad side fins open like fans as you let the fish go.",
	"The long narrow beak makes scarcely a dent in the surface when the fish turns.",
	"The bright sides flash in time with the others beyond the pilings.",
	"The dark upright fin folds as the fish noses back under the boards.",
	"A dark thumbprint behind each gill looks almost like a wharf inspector’s mark.",
	"It pours over the edge of your palm like a scrap of wet sailcloth.",
	"The little feelers around the mouth explore the weed caught on your line.",
	"The spots show up first, then the silver flank. One flick and both are gone.",
	"It backs into the dark between two piles as neatly as a rope passing through a ring.",
	"The wings lift a little sandstorm. By the time it settles you can barely pick out the outline.",
	"Round as a supper dish. It gives one shove and settles into its own patch of sand.",
	"A dark spot marks each flank. Against the evening light the fin spines stand out like rigging.",
	"Its wide mouth and odd little lure draw quite a portrait in the margins of the book.",
	"A long flat shadow glides away along the bottom, well beyond the edge of the pier."
]
const TIDES := ["High water","Ebb tide","Low water","Flood tide"]
const FEEDING_WATER := [0,1,2,1]
const SIGNS := [
	"The high-water mark is wet. Small fish comb the growth on the pilings.",
	"Foam streams past the harbour mouth. Shoals gather in the channel.",
	"The slipway shows its last iron rung. Look for dimples over the sand.",
	"A ribbon of clear water pushes up the channel. Silver backs turn in it."
]

static func tide(night: int) -> int:
	return posmod(night-1,TIDES.size())

static func weights(zone: int, bait := -1, water := -1, rarity_bonus := 0) -> PackedInt32Array:
	var result := PackedInt32Array()
	for id in SPECIES.size():
		var fish: Array = SPECIES[id]
		var weight: int = WEIGHTS[fish[1]]
		if fish[2] == zone: weight *= 2
		if TAKES[id] == bait: weight *= 2
		if water >= 0 and fish[2] == FEEDING_WATER[water] and fish[2] == zone: weight *= 2
		if rarity_bonus > 0: weight *= Gear.rarity_factor(fish[1],rarity_bonus)
		result.append(weight)
	return result

static func index_for(weights_by_species: PackedInt32Array, ticket: int) -> int:
	for i in weights_by_species.size():
		ticket -= weights_by_species[i]
		if ticket < 0: return i
	return -1

const KEEPSAKES := ["jet_button","tram_token","net_float","oil_seal"]
const JUNK := ["rusty_hook","boot_sole","rope_end","tin_lid","cracked_cork","bottle_neck","bent_nail"]
const FINDS := {"chest":"Oilskin lootbox","drink":"Drink voucher","hint":"Hint voucher","jet_button":"Jet mourning button","tram_token":"Punched tram token","net_float":"Blue glass net float","oil_seal":"Whaler’s barrel seal",
	"rusty_hook":"Rusty hook","boot_sole":"Waterlogged boot sole","rope_end":"Frayed rope end",
	"tin_lid":"Rusted tin lid","cracked_cork":"Split cork","bottle_neck":"Broken bottle neck","bent_nail":"Bent ship nail"}
const PRIZE_PERKS := {
	"jet_button":["black",7,"item_brass_coat_button"], "tram_token":["relay",9,"item_bent_tram_token"],
	"net_float":["haul",8,"item_small_haul_note"], "oil_seal":["build",10,"item_table_docket"],
}
const DAILY_CASTS := 10
const IVORY_CATCH_CAST := 100
const FISH_TICKETS := 500

static func water_night(game) -> int:
	return int(game.apartment().night) + int(game.apartment().get("pier_tide",0))

static func keepsake(id: String) -> Dictionary:
	var perk: Array = PRIZE_PERKS[id]
	return {"id":"fishing/"+id,"name":FINDS[id],"tier":1,"kind":"capture",
		"condition":perk[0],"value":perk[1],"art":perk[2],"provenance":"Recovered at Sunset Pier."}

static func casts_used(game) -> int:
	var log: Dictionary = game.apartment().get("pier_day",{})
	return log.get("casts",0) if log.get("night",-1) == water_night(game) else 0

static func total_landings(home: Dictionary) -> int:
	var total := 0
	for records: String in ["pier_creel","pier_finds"]:
		for entry: Dictionary in home.get(records,{}).values():
			total += int(entry.get("count",0))
	return total

static func land(game,fish: Dictionary) -> bool:
	var used := casts_used(game)
	if used >= DAILY_CASTS: return false
	var home: Dictionary = game.apartment()
	var prior: Dictionary = home.get("pier_day",{})
	var before_prize := {}
	var tide = game.Ladder.TideRoute
	if game.Ladder.active(game) and not tide.has_found(game,tide.PIER_PIECE):
		# The catch book already holds the number of successful casts in older saves.
		if total_landings(home) + 1 >= IVORY_CATCH_CAST:
			before_prize = game.profile.duplicate(true)
			tide.award(game,tide.PIER_PIECE)
	home.pier_day = {"night":water_night(game),"casts":used+1}
	if record_landing(game,fish):
		if not before_prize.is_empty(): fish.landing_prize = tide.PIER_PIECE
		return true
	if not before_prize.is_empty(): game.profile = before_prize
	else: home.pier_day = prior
	return false

static func category(ticket: int, set_tier := -1) -> String:
	# The additional legendary tickets replace junk. The fish, box and voucher rates stay fixed.
	var rare_tickets := 10 if set_tier == Gear.LEGENDARY else 1
	if ticket <= rare_tickets: return "moby"
	if ticket <= rare_tickets+10: return "chest"
	if ticket <= rare_tickets+30: return "drink"
	if ticket <= rare_tickets+70: return "hint"
	if ticket <= rare_tickets+170: return "keepsake"
	if ticket <= 1000-FISH_TICKETS: return "junk"
	return "fish"

static func completion(game) -> int:
	return book(game).size() + game.apartment().get("pier_finds",{}).size() + int(game.apartment().get("moby_landings",0)>0)

# A PB already contains everything needed to recognise champions in older journals.
# The legendary white cod exceeds the ordinary cod range.
static func is_champion(species: Array, length_cm: int) -> bool:
	return length_cm >= int(species[4])

static func field_guide_stamp(game) -> String:
	var catches := book(game)
	if catches.size() < SPECIES.size(): return ""
	var final_night := 1
	for fish in SPECIES:
		if not catches.has(fish[0]): return ""
		final_night = maxi(final_night,catches[fish[0]].first_night)
	return "Field guide complete · 30/30 species · Night %d" % final_night

static func species_odds(id: int, zone: int, bait: int, water: int, rarity_bonus := 0) -> float:
	var rates := weights(zone,bait,water,rarity_bonus)
	var total := 0
	for rate in rates: total += rate
	return 100.0 * FISH_TICKETS / 1000 * rates[id] / total

static func draw(zone: int,rng: RandomNumberGenerator,bait := -1,water := -1,gear := {}) -> Dictionary:
	var kind := category(rng.randi_range(1,1000),int(gear.get("set_tier",-1)))
	if kind == "junk": return {"find":JUNK[rng.randi_range(0,JUNK.size()-1)]}
	if kind == "keepsake": return {"find":KEEPSAKES[rng.randi_range(0,KEEPSAKES.size()-1)]}
	if kind in ["chest","drink","hint"]: return {"find":kind}
	if kind == "moby":
		return {"id":11,"length":164,"moby":true}
	var rates := weights(zone,bait,water,int(gear.get("rarity_weight",0)))
	var total := 0
	for weight in rates: total += weight
	var id := index_for(rates,rng.randi_range(0,total-1))
	var fish: Array = SPECIES[id]
	var length := mini(rng.randi_range(fish[3],fish[4]),rng.randi_range(fish[3],fish[4]))
	length = mini(fish[4],roundi(length*(100+int(gear.get("length_bonus",0)))/100.0))
	return {"id":id,"length":length}

static func book(game) -> Dictionary:
	return game.apartment().get_or_add("pier_creel",{})

static func record_landing(game,fish: Dictionary) -> bool:
	if fish.has("find"): return land_find(game,fish)
	var creel := book(game)
	var species: String = SPECIES[fish.id][0]
	var prior: Dictionary = creel.get(species,{})
	creel[species] = {"count":int(prior.get("count",0))+1,"best":maxi(fish.length,prior.get("best",0)),"first_night":prior.get("first_night",game.apartment().night)}
	if fish.has("conditions") and (prior.is_empty() or fish.length > prior.best):
		creel[species].best_conditions = fish.conditions
	elif prior.has("best_conditions"): creel[species].best_conditions = prior.best_conditions
	var old_sightings: int = game.apartment().get("moby_landings",0)
	if fish.get("moby",false): game.apartment().moby_landings = old_sightings+1
	if game.save() == OK: return true
	if fish.get("moby",false): game.apartment().moby_landings = old_sightings
	if prior.is_empty(): creel.erase(species)
	else: creel[species] = prior
	return false

static func land_find(game,catch_info: Dictionary) -> bool:
	var id: String = catch_info.find
	var home: Dictionary = game.apartment()
	var finds: Dictionary = home.get_or_add("pier_finds",{})
	var prior: Dictionary = finds.get(id,{})
	finds[id] = {"count":int(prior.get("count",0))+1,"first_night":prior.get("first_night",home.night)}
	var profile: Dictionary = game.profile
	if id == "chest" and game.Ladder.active(game):
		var run: Dictionary = game.Ladder.book(game)
		var box: Dictionary = game.Ladder.queue_fishing_box(game,int(Gear.bonuses(game).rarity_weight))
		if game.save() == OK:
			catch_info.contents = box.tier.capitalize()+" lockbox recovered · Added to Collection"
			catch_info.box_tier = box.tier
			return true
		run.boxes.pop_back()
		run.box_serial -= 1
		if prior.is_empty(): finds.erase(id)
		else: finds[id] = prior
		return false
	var old_collection: Dictionary = Collectibles.account(profile)
	var new_keepsake := false
	var keepsake_id := "fishing/"+id
	var loot_state: int = game.loot.rng.state
	var junk_state: int = game.loot.junk_rng.state
	if id == "chest":
		# Roll on a copy so a failed write leaves the collection untouched.
		var staged := {"collectibles":old_collection.duplicate(true)}
		var prize: Dictionary = game.loot.roll_reward(staged,"Sunset Pier")
		profile.collectibles = staged.collectibles
		catch_info.contents = game.loot.item(prize.id).name if not prize.duplicate else Collectibles.JUNK.get(prize.junk,"Empty wrapping")
	elif id == "hint": game.grant_advice_voucher()
	elif id == "drink": profile.drink_vouchers = game.drink_vouchers()+1
	elif id in KEEPSAKES and game.Ladder.active(game):
		new_keepsake = game.loot.gift(profile,keepsake_id)
		catch_info.contents = "Added to your keepsakes" if new_keepsake else "Already in your collection"
	if game.save() == OK: return true
	if id == "chest":
		profile.collectibles = old_collection
		game.loot.rng.state = loot_state
		game.loot.junk_rng.state = junk_state
	elif id == "hint": profile.advice_vouchers -= 1
	elif id == "drink": profile.drink_vouchers -= 1
	elif id in KEEPSAKES and game.Ladder.active(game):
		if new_keepsake: old_collection.owned.erase(keepsake_id)
		catch_info.erase("contents")
	if prior.is_empty(): finds.erase(id)
	else: finds[id] = prior
	return false
