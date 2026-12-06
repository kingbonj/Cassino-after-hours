extends RefCounted

const FishingGear = preload("res://scripts/fishing_gear.gd")
# Save indices are permanent. Each entry gives the name, public table milestone,
# dress code (street, tailored, evening), and the garment's practical use.
const CLOTHES = [
	["Work clothes",0,0,""], ["Tailored jacket",4,1,""], ["Evening suit",8,2,""],
	["Riveter's overalls",1,0,"build"], ["Kitchen whites",1,0,"bar"], ["Messenger greatcoat",1,0,"ace"],
	["Tally clerk's waistcoat",2,0,"spade"], ["Bargeman's slicker",2,0,"sweep"], ["District nurse's uniform",2,0,"bar"],
	["Stoker's woolens",3,0,"build"], ["Relief kitchen apron",3,0,"bar"], ["Rail porter's suit",4,1,"ace"],
	["Newsroom tweed",4,1,"spade"], ["Mechanic's boiler suit",4,0,"build"], ["Dealer's green visor",5,1,"spade"],
	["Swing band tuxedo",8,2,"sweep"], ["Station inspector's coat",5,1,"ace"], ["Cinema usher's uniform",5,1,"bar"],
	["Inquiry trench coat",6,1,"ace"], ["Singer's beaded dress",8,2,"bar"], ["Steward's blue serge",6,1,"sweep"],
	["Chalk stripe suit",7,1,"build"], ["Dispensary smock",7,0,"bar"], ["Cloakroom velvet",7,1,"spade"],
	["Customs officer's coat",8,1,"ace"], ["Auctioneer's frock coat",8,2,"spade"], ["Conservator's leathers",9,1,"build"],
	["Silver flapper dress",9,2,"sweep"], ["Palace footman's livery",9,2,"bar"], ["Barrister's gown",10,2,"ace"],
	["Vault examiner's pinstripes",10,2,"build"], ["Burgundy smoking jacket",11,2,"bar"], ["Midnight opera cape",12,2,"sweep"],
	["Astronomer's coat",0,1,"ace"], ["Archivist's habit",0,1,"spade"], ["Cultist robes",0,2,"rite"],
	["Embroidered circus waistcoat",0,1,""], ["Tide clerk’s brass-button waistcoat",0,1,""], ["Winter club’s cream bath coat",0,1,""], ["Blackwater signal crew coat",0,1,""], ["Tallow Stage crew jacket",0,1,""],
	["Lantern Electric usher’s jacket",0,1,""], ["Low Water rowing blazer",0,1,""], ["Cable House clerk’s jacket",0,1,""], ["Last Oil market coat",0,1,""],
	["Scarlet corner dinner jacket",0,2,"straight"],
	["Wharf canvas jacket",0,0,"fishing"], ["Canvas deck smock",0,0,"fishing"],
	["Estuary waxed coat",0,0,"fishing"], ["Channel oilskin jacket",0,0,"fishing"],
	["Plum storm oilskin",0,0,"fishing"], ["Amber skipper’s coat",0,0,"fishing"]
]
const USE = {"":"No table bonus.", "bar":"House drinks cost one credit less.", "build":"Capturing a build adds 3 contract points.",
	"ace":"Capturing an ace adds 3 contract points.", "spade":"Capturing spades adds 2 contract points.",
	"sweep":"A sweep adds 4 contract points.", "straight":"Taking one loose card of the same rank adds 4 points.", "rite":"Admits the sworn bearer to the last two Observatory seats.",
	"fishing":"Shortens waits for bites at Sunset Pier."}

const SCARLET_JACKET := 45
const CULTIST_ROBES := 35
const CTHULHU_ROBES_NAME := "Cthulhu cultist robes"
const CAMPAIGN_EFFECTS := {1:"bar",2:"sweep",36:"sweep",37:"build",38:"bar",39:"ace",40:"spade",
	41:"bar",42:"sweep",43:"build",44:"spade"}
const SCORING := {"build":3,"ace":3,"spade":2,"sweep":4,"cassino":8,"straight":4}

static func rarity(index: int) -> int:
	var fishing_tier := FishingGear.outfit_tier(index)
	if fishing_tier >= 0: return fishing_tier
	if index == 33: return 5
	if index >= 33: return 5 if index == CULTIST_ROBES else 4
	return clampi(ceili(float(CLOTHES[index][1])/3.0),0,4)

static func capture_value(use: String, tier := -1) -> int:
	var base := int(SCORING.get(use,0))
	return base * clampi(tier,1,5)

static func name_for(game, index: int) -> String:
	if index == CULTIST_ROBES and game.Ladder.active(game) and game.Ladder.TideRoute.defeated(game):
		return CTHULHU_ROBES_NAME
	return CLOTHES[index][0]

static func effect(game, index := -1) -> String:
	if index < 0: index = int(game.apartment().outfit)
	index = clampi(index,0,CLOTHES.size()-1)
	var use: String = CLOTHES[index][3]
	if not game.Ladder.active(game): return use
	return ladder_effect(index, game.Ladder.TideRoute.defeated(game))

static func ladder_effect(index: int, occult_earned: bool) -> String:
	if index == CULTIST_ROBES: return "cassino" if occult_earned else ""
	return CAMPAIGN_EFFECTS.get(index,CLOTHES[index][3])

static func ladder_tooltip(index: int, occult_earned: bool) -> String:
	var fishing_tier := FishingGear.outfit_tier(index)
	if fishing_tier >= 0:
		return "%s\n%s\n%s" % [CLOTHES[index][0],FishingGear.wait_text(fishing_tier),FishingGear.pair_text(fishing_tier)]
	var use := ladder_effect(index,occult_earned)
	var trigger: String = {"build":"Capturing a build","ace":"Capturing an ace","spade":"Capturing spades",
		"sweep":"A sweep","straight":"Taking a single loose card of the same rank","cassino":"Capturing Big or Little Cassino"}.get(use,"")
	var detail: String = USE.get(use,"") if trigger.is_empty() else "%s adds %d campaign points." % [trigger,capture_value(use,rarity(index))]
	var name: String = CTHULHU_ROBES_NAME if use == "cassino" else CLOTHES[index][0]
	return "%s\n%s" % [name,detail] + ("\nLegendary · Victory at the Tide Observatory" if use == "cassino" else "")

static func capture_points(use: String, context: Dictionary, tier := -1) -> int:
	var applies := false
	match use:
		"build": applies = context.builds > 0
		"sweep": applies = context.sweep
		"ace": applies = context.cards.any(func(card): return card.rank == 1)
		"spade": applies = context.cards.any(func(card): return card.suit == "♠")
		"cassino": applies = context.cassino
		"straight": applies = context.get("straight_match",false)
	return capture_value(use,tier) if applies else 0

static func grant(game, index: int) -> void:
	game.apartment().get_or_add("garments",{})[str(index)] = true

# A trade recognises its own. Each conversation gives a new evening outfit.
const ALTERATIONS = {
	"jazz":[17,19,"An usher knows an empty box. Who was the band playing to?","Box four sold out every night for six weeks. Never a coat on its peg. The singer left this dress for whoever finally asked."],
	"vault":[7,24,"I worked the quay. Why is there salt on a sealed strongbox?","Because the boxes come upriver empty and go back heavy. Here, take the customs coat. The man who wore it won't be asking for it."],
	"penthouse":[20,28,"That is a service bell. Who answers the fourth ring?","We stop at three in this house. The fourth wire goes downstairs. Take the spare livery if you want to be counted with the staff."]
}

static func owned(game, index: int) -> bool:
	if index < 0 or index >= CLOTHES.size():
		return false
	if game.Ladder.active(game): return index == 0 or game.apartment().get("garments",{}).has(str(index))
	if game.QuestRewards.pending(game).has("garment/"+str(index)): return false
	if index >= 36: return game.apartment().get("garments",{}).has(str(index))
	if index < 33:
		var home: Dictionary = game.apartment()
		var earned: Dictionary = home.get_or_add("garments",{})
		if earned.has(str(index)):
			return true
		if game.tailor_progress() < CLOTHES[index][1]:
			return false
		for request: Array in ALTERATIONS.values():
			if index == request[1] and not home.get("alterations",{}).has(str(index)):
				return false
		match index:
			15:
				if not game.profile.get("band_voucher_paid",false): return false
			21:
				if not game.profile.colors.values().any(func(w): return not w.get("paid_commissions",{}).is_empty()): return false
			26:
				if not game.profile.get("score_puzzles",{}).values().any(func(r): return r.get("solved",false)) and not game.profile.colors.values().any(func(w): return w.get("puzzle_solved",false)): return false
		earned[str(index)] = true
		return true
	var tide: Dictionary = game.Tide.book(game)
	if index == 35:
		return tide.get("vestments",0) == 2
	return tide.fragments.size() >= index - 32

static func requirement(index: int) -> String:
	if FishingGear.outfit_tier(index) >= 0: return "Purchase at the Fishing Shop."
	match index:
		19: return "Clear table 8. Ask the Jazz Club bartender about box four in the cinema usher's uniform."
		24: return "Clear table 8. Wear the bargeman's slicker and ask the Vault bartender about the strongbox."
		28: return "Clear table 9. In steward's blue serge, ask the Penthouse bartender about the fourth ring."
		15: return "Clear table 8 and bring the Jazz Club its two band receipts."
		21: return "Clear table 7 and finish a visiting regular's commission."
		26: return "Clear table 9 and solve a challenge offered at a venue."
		33: return "Recover one egg fragment."
		34: return "Recover two egg fragments."
		35: return "Complete the vestments appointment with the assembled egg."
	return "Clear table %d." % CLOTHES[index][1] if CLOTHES[index][1] else "Available from the start."

static func pin_tooltip(game) -> String:
	var destination := "the final public table"
	if not game.ticket(game.LEVELS).is_empty():
		destination = game.venue_at(game.LEVELS).name
	return "Silver lapel pin\nWear an evening outfit, then pin this to its lapel in the wardrobe. The door staff at %s check for both." % destination

static func use_tooltip(game, index: int) -> String:
	var clothes: Array = CLOTHES[index]
	if game.Ladder.active(game): return ladder_tooltip(index,game.Ladder.TideRoute.defeated(game))
	var lines := PackedStringArray([str(clothes[0])])
	var use: String = USE[clothes[3]]
	if clothes[3] != "rite": lines.append(use)
	var dress: int = clothes[2]
	var dress_use := ["Wear this at public tables where street clothes are welcome.","Wear this to public tables that ask for tailored dress.","Wear this to public tables that ask for tailored or evening dress."][dress] as String
	for level in range(game.LEVELS,0,-1):
		if game.required_dress(level) != dress or game.ticket(level).is_empty(): continue
		var room: String = game.venue_at(level).name
		dress_use += " It meets the dress code at %s." % room
		if level == game.LEVELS: dress_use += " Pin the silver lapel pin to it as well."
		break
	lines.append(dress_use)
	for site in ALTERATIONS:
		var alteration: Array = ALTERATIONS[site]
		if index != alteration[0] or game.apartment().get("alterations",{}).has(str(alteration[1])): continue
		for level in range(1,game.LEVELS+1):
			var venue: Dictionary = game.venue_at(level)
			if venue.id != site or game.ticket(level).is_empty(): continue
			var actor: String = game.staff.roster[site].bar
			if game.Social.refuses(game,actor) or game.Household.distant(game,actor) or not game.patron_available(actor): break
			var contact := actor if game.apartment().get("personal_introductions",{}).has(actor) else "the bartender"
			var topic: String = {"jazz":"box four","vault":"the salt on the strongbox","penthouse":"the fourth service bell"}[site]
			lines.append("Wear this and ask %s at %s about %s." % [contact,venue.name,topic])
			break
	if index in [33,34]:
		var tide: Dictionary = game.Tide.book(game)
		var step: int = tide.get("vestments",0)
		if tide.egg and step < 2 and index == [34,33][step]:
			var evidence := "the accession mark inside the hem" if step == 0 else "the needle holes in the hem"
			lines.append("Wear this to the Keeper’s Stair and speak to the keeper about %s." % evidence)
	elif index == 35:
		lines.append("Wear the robes to take the fifth and sixth seats at the Tide Observatory.")
	return "\n".join(lines)

static func wear(game, index: int) -> bool:
	if not owned(game,index):
		return false
	var home: Dictionary = game.apartment()
	home.outfit = index
	if CLOTHES[index][2] < 2:
		home.pin = false
	return true

static func garment(game) -> Array:
	return CLOTHES[clampi(int(game.apartment().outfit),0,CLOTHES.size()-1)]

static func fitting(game) -> bool:
	var tide: Dictionary = game.Tide.book(game)
	var step: int = tide.get("vestments",0)
	if not tide.egg or step >= 2 or game.apartment().outfit != [34,33][step] or not owned(game,[34,33][step]):
		return false
	tide.vestments = step + 1
	if step == 0:
		game.Tide.note(game,"hem","The missing constellation","The keeper gives you a hem pricked with holes. Wear the astronomer's coat and return to Appointments to read it against the harbour lights.")
	else:
		game.QuestRewards.offer(game,"garment","35",CLOTHES[35][0],USE.rite,"The keeper")
		game.Tide.note(game,"robes","A garment with no name","The keeper folds the stitched cloth into your arms. Wear the cultist robes when the fifth chair turns toward the sea.")
	return true
