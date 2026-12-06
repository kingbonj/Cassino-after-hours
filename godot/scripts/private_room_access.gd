extends RefCounted

const CUPBOARD := "lock-in"
const PASSWORD := "A blank for the night shift."
const ADDRESS := "private/key_cupboard_address"
const KNOWLEDGE := "private/key_cupboard_password"
const TIP := "private/key_cupboard_signing"
const GUIDANCE_COST := 2
const FAVOUR_OFFER := 5
const ORGANISER := "Percy Burr"

const ROOM_DETAILS := {
	"cellar":"The Harbour Fellowship keeps its lodgings list by the door. The purse is laid out before play. A separate saucer takes contributions for the next worker who needs a bed.",
	"boiler":"The shift board hangs over a long bench. The boiler crew settle their stakes before relief arrives. The late crew can watch, but getting called to the gauges ends their evening.",
	"billiards":"The Gilded Circle sets the sponsors’ chairs along one wall. The scorer keeps the public qualifiers on a separate sheet so a player without a sponsor can still earn a place.",
	"lock-in":"The locksmiths leave their work aprons on the rail outside. Their own names go in the scorebook. The cabinet jobs are discussed across the bench and stay in the room.",
	"speakeasy":"The Meridian Fellowship keeps its charts flat under weights. Members bring working copies to the score table so a wet coat or a spilled glass never costs them an original.",
	"carriage":"Rail staff sit at the end nearest the service door. They work the stops in turns and keep their own tally, even when the published match sheet goes back to the press.",
	"jazz":"The Palimpsest Society leaves two stools by the archive cupboard. A person bringing a photograph can compare it with the society’s copy before deciding whether to let it go.",
	"salon":"The tailor’s customers use the public fitting rooms. This one keeps the trade’s own order book, and the people who wrote the orders can come here between games to check a date.",
	"casino":"The Lantern Vigil keeps the service door clear wide enough for a laundry trolley. Players hang their coats on the outer rail. Anyone called to work can reach the passage without crossing the table.",
	"penthouse":"The linen crew keep their receipts in bundles by collection day. They play here after the laundry leaves. Palace guests who want to see a delivery note have to ask the person who signed it.",
	"vault":"The Society of the Bereaved gives each family its own drawer. Two people can leave accounts of the same night without either having to sign the other’s copy.",
	"host":"The Inner Circle keeps a guest list and a seating register on separate stands. Putting your name down to watch earns you a place at the rail. A player signs at the cloth.",
}

# The two custody choices keep their original order for careers with an existing filing.
# Each entry describes what the winner can see, who takes the original and what
# changes in the room by the next shift.
const DISTRICT_AWARDS := [
	{"description":"The Fellowship has passed this brass counter between scorers so long it has worn an oval hollow in the chalk ledge. The clerk wants it for the cabinet. The regulars still count with it.","choices":[
		["Return the counter to the chalk ledge","The scorer sets it down in its old hollow. The clerk takes a rubbing for the cabinet.","A little girl reaches up and pushes the brass counter along the chalk line. The scorer waits for her to count four before he starts another hand."],
		["Lodge the counter with the clerk","The clerk wraps it in a scrap of green baize. A scorer traces its outline on a penny washer.","The brass counter sits in the cabinet with a card inviting former scorers to sign the mount. At the cloth the washer has already acquired a thumbprint of chalk."]]},
	{"description":"A chip in the saint’s halo catches on the next guest card the cashier stamps. A kitchen runner has brought a stack of meal chits. The cashier wants to finish the sponsors’ cards first.","choices":[
		["Lend the seal to the kitchen","The runner takes the seal downstairs with a pad of folded cloth to put under the chits.","Two scullery hands bring up their stamped chits and sit down to supper while the plates are still hot. A sponsor at the next table has had to sign for his own guest."],
		["Ask the cashier for an impression","The cashier keeps the seal and gives the runner a wax impression to take downstairs.","Beside the sponsors’ guest book lies the kitchen’s wax impression. A waiter matches the nick in each meal chit against it. It takes him a moment, but he lets the runner through."]]},
	{"description":"The manifest is a tally of watches aboard the Meridian. A crewman wants everyone who served to hear the list. The inspector has brought an envelope and asked for the carbon.","choices":[
		["Read the crew list on the quay","The crew takes the sheet down to the landing to read the watch names aloud.","There’s tea at the rail for a man whose name they read out. He has brought his old oilskins. He wants the youngest porter here to have them."],
		["Seal the carbon for the inspector","The inspector takes the carbon, signs the flap and leaves the crew the top sheet.","One bench has been moved behind a screen. The inspector is hearing the watchmen one at a time. A man who wouldn’t speak on the quay has taken off his cap and gone in."]]},
	{"description":"The archivist opens the ledger at a supper bill. The total is legible, but a strip of black ink covers the names of everyone who ate. The relief hall has asked for an account of the money.","choices":[
		["Show June the covered entry","The archivist wraps the book for June. The names remain under the ink.","The ledger is back from the kitchen with a recipe tucked into the fold. It says how many portions the money bought. There is enough to make the supper again and no guest list to pass round."],
		["Send the entry to the relief hall","A runner takes the relief hall the covered page between two stiff boards and signs it out.","A slip from the relief hall lists the cost by pot and loaf. The hall has asked the cooks to set the price next time. The space for the diners’ names is still blank."]]},
	{"description":"Two negatives of a winter shop window hang over the drying tray. The rail wants to hang them together. The laundry has offered its own lamp and clean glass for making prints.","choices":[
		["Hang the two negatives together","The scorer clips the sleeves side by side and draws the curtain back from the rail.","Visitors stand shoulder to shoulder trying to agree on the lettering in the glass. Someone has pinned up two different readings. The steward has left both in place."],
		["Send a print to the laundry","A laundry runner carries a print away between two shirt boards.","A print has come back in a clean pillowcase. The laundry used its big lamp to bring up the lettering in the glass. Staff who couldn’t leave their shift have initialled the back."]]},
	{"description":"A wager crossed out before play has no receipt number. The scorer wants an entry for the members’ minutes. The printer thinks a withdrawal slip would spare the next player an argument.","choices":[
		["Enter the withdrawal in the minutes","The secretary copies the scorer’s cancellation into the members’ book.","A player who cannot meet the stake asks to withdraw. The chair opens the minutes to your entry. His coins go back across the cloth before the cards come out."],
		["Ask the printer for a proof","The printer pockets a tracing. The scorer keeps the cancelled wager with the night’s papers.","A pad of withdrawal slips hangs by the purse. The first stub is gone. A player can now settle the matter at the desk without explaining it to a roomful of strangers."]]},
	{"description":"The counterfoil is the scorer’s half of a seat ticket. Two families have asked to see the marks at the foot. The clerk would rather read them out than let a roomful of people handle the paper.","choices":[
		["Have the clerk read the last line","The clerk reads the pencilled seat count aloud and files the counterfoil beside the seating register.","From the back bench an older woman asks the clerk to read it once more. This time he carries the book down to her instead of calling the figures across the room."],
		["Let the families keep the counterfoil","The families take the counterfoil in its sleeve. The clerk notes who has it beside the seat count.","The sleeve comes back with two squares of paper inside. Each family copied what it could read. Neither copy has been laid over the other."]]},
]

# A sealed exhibit is still in the clerk's custody. Nobody in the room sees its
# contents through this follow-up unless the player released it to them.
const ANNEX_RETURNS := {
	"boiler":["Two stokers compare their pay envelopes beside the rota. The clerk’s receipt number is all they can put against the empty hook. Each signs for his own shift before the board comes down.","A relief stoker runs a thumb over the token on the board. He pencils in the hour he actually took the gauge. The timekeeper has to come round the bench to read it."],
	"lock-in":["A cabinet fitter brings a worn blank to the rail. There’s a receipt where the key ought to be. He takes his own measurements and wraps the blank up again.","On the bench a young cutter holds a practice blank against the locksmith’s tracing. The job number is visible. The ledger of customers’ names stays shut under the master’s elbow."],
	"carriage":["The porters have clipped the clerk’s receipt to their own tally. The disputed punches are still blank on the railway copy. Nobody has put a passenger’s name there on a guess.","Two rail clerks are sharing one pencil. Where they used to add the punches together, the office has put a bracket round the pair and asked the crew to initial its own count."],
	"salon":["An apprentice has taken a fresh measurement from the customer. She leaves the old date off the new order. The cuff is still sealed and the cutter won’t let her copy a date she hasn’t seen.","Beside the measuring tape is a slip with two spaces, one for the fitting and one for the receipt. A customer wants to know why. The cutter opens his own order book to show her."],
	"penthouse":["A Palace runner asks to borrow the blue ticket. All the linen clerk can give him is the receipt number. He has to wait while the laundry counts the bundles in front of him.","A laundry hand comes up the service stairs with the laundry’s list of van numbers. The Palace runner counts the bundles with her before either signs the tally."],
}

static func return_scene(game, site: String) -> String:
	if not game.Ninth.active(game) or game.match_in_progress() or game.venue().id != site: return ""
	var index: int = game.Circuit.district(site)
	if index < 0: return ""
	var room: Dictionary = game.circuit_room(index)
	if game.apartment().night <= int(room.get("filing_nights",{}).get(site,0)): return ""
	if ANNEX_RETURNS.has(site):
		if not room.get("receipts",{}).has(site): return ""
		return ANNEX_RETURNS[site][int(room.receipts[site])]
	if not room.has("disclosure"): return ""
	return DISTRICT_AWARDS[index].choices[int(room.disclosure)][2]

static func protected_room(game, site: String) -> bool:
	return site == CUPBOARD and game.Ninth.active(game)

static func organiser_at_door(game) -> bool:
	return game.Week.open(CUPBOARD,game.apartment().night) and game.patron_available(ORGANISER) and not game.Social.refuses(game,ORGANISER) and game.at_night_post(ORGANISER,CUPBOARD) and game.NightRoster.busy(game,ORGANISER,CUPBOARD).is_empty()

static func knows_password(game) -> bool:
	return game.Ninth.Knowledge.learned(game,KNOWLEDGE)

static func discovered(game) -> bool:
	return game.Ninth.Knowledge.learned(game,ADDRESS) or knows_password(game) or game.local_qualification(CUPBOARD).invited

static func can_ask_directions(game) -> bool:
	if not protected_room(game,game.venue().id) or game.match_in_progress() or discovered(game): return false
	return game.at_night_post("Martin Fuse",CUPBOARD) and not game.Social.refuses(game,"Martin Fuse")

static func discover(game) -> bool:
	if not can_ask_directions(game): return false
	return remember(game,ADDRESS,"Martin Fuse","directions from the bar")

static func remember(game, id: String, source: String, channel: String) -> bool:
	var before: Dictionary = game.profile.duplicate(true)
	if not game.Ninth.Knowledge.receive(game,id,source,channel,"player","firsthand"): return false
	if game.save() == OK: return true
	game.profile = before
	game.capture_snapshot()
	return false

static func can_learn(game) -> bool:
	if not protected_room(game,game.venue().id) or game.match_in_progress() or not discovered(game) or knows_password(game): return false
	if not game.at_night_post("Martin Fuse",CUPBOARD) or game.Social.refuses(game,"Martin Fuse"): return false
	return game.relationship_value("Martin Fuse") >= 6 or game.local_qualification(CUPBOARD).invited

static func teach(game) -> bool:
	if not can_learn(game): return false
	return remember(game,KNOWLEDGE,"Martin Fuse","said quietly at the bar")

static func can_offer_favour(game) -> bool:
	if not protected_room(game,game.venue().id) or game.match_in_progress() or not discovered(game): return false
	if knows_password(game) or can_learn(game) or game.circuit_file().get("fuse_refused_payment",false): return false
	return game.at_night_post("Martin Fuse",CUPBOARD) and not game.Social.refuses(game,"Martin Fuse")

static func offer_favour(game) -> bool:
	if not can_offer_favour(game) or game.progress(game.state.color).credits < FAVOUR_OFFER: return false
	var before: Dictionary = game.profile.duplicate(true)
	game.circuit_file().fuse_refused_payment = true
	game.change_relationship("Martin Fuse",-1)
	if game.save() == OK: return true
	game.profile = before
	game.capture_snapshot()
	return false

static func can_buy_guidance(game) -> bool:
	return protected_room(game,game.venue().id) and not game.match_in_progress() and not game.Ninth.Knowledge.learned(game,TIP) and game.relationship_value(ORGANISER) >= 4 and organiser_at_door(game)

static func buy_guidance(game) -> bool:
	if not can_buy_guidance(game): return false
	var wallet: Dictionary = game.progress(game.state.color)
	if wallet.credits < GUIDANCE_COST: return false
	var before: Dictionary = game.profile.duplicate(true)
	if not game.Ninth.Knowledge.receive(game,TIP,ORGANISER,"paid for a copy of the qualifying rules","player","firsthand"): return false
	wallet.credits -= GUIDANCE_COST
	if game.save() == OK: return true
	game.profile = before
	game.capture_snapshot()
	return false
