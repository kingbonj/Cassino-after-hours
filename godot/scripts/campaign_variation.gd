class_name CampaignVariation
extends RefCounted

const Rules = preload("res://scripts/rules.gd")
const ROUTES = {
	"red": [[0, 1, 2], [0, 1, 2], [0, 1, 2]],
	"orange": [[2, 0, 1], [0, 2, 1], [0, 2, 1]],
	"yellow": [[1, 2, 0], [2, 1, 0], [2, 0, 1]],
	"green": [[0, 2, 1], [1, 2, 0], [1, 0, 2]],
	"blue": [[1, 0, 2], [0, 2, 1], [2, 1, 0]],
	"indigo": [[2, 1, 0], [1, 0, 2], [1, 2, 0]],
	"violet": [[0, 1, 2], [2, 0, 1], [0, 2, 1]],
	"black": [[1, 2, 0], [0, 1, 2], [2, 0, 1]],
	"white": [[2, 0, 1], [2, 1, 0], [1, 0, 2]],
	"secret": [[2, 1, 0], [1, 2, 0], [2, 1, 0]],
}
const ARCS = {
	"red": ["Cover the cellar’s tabs.", "Settle accounts with the club.", "Make the house pay out."],
	"orange": ["Carry the biggest haul out of the back rooms.", "Build a reputation for taking whole groups.", "Empty the palace’s shelves."],
	"yellow": ["Close the rooms clean.", "Find tables worth sweeping.", "Leave the house an empty felt."],
	"green": ["Find a rhythm in the back rooms.", "Keep the beat through changes of venue.", "Hold a streak on the palace floor."],
	"blue": ["Make a name as a builder.", "Reclaim your work from the club’s poachers.", "Bring your builds through the vault."],
	"indigo": ["Introduce the court to the cellar.", "Switch leads with the Lantern Club.", "Take the palace on alternating turns."],
	"violet": ["Start with the smallest cards.", "Make the low cards count in the club.", "Show the palace what small change buys."],
	"black": ["Follow the spades through the back rooms.", "Learn where the club keeps its good silver.", "Claim the Cassinos from the house."],
	"white": ["Find all four colors in the cellar.", "Mix the club’s suits and abilities.", "Assemble a full spectrum at the palace."],
	"secret": ["Listen for what moves behind the felt.", "Learn which builds the club leaves unattended.", "Turn the Host’s table against itself."],
}
# A sample decision for the deck shelf and the retry desk.
const PLAYBOOK = {
	"standard": ["The harbour press", "Play a seven to take a single loose seven and print your First Impression. Later, improve your Straight Count cards at Title Upgrades."],
	"red": ["Poppy", "Take the sure capture. Play a card with the Till ability as your capturing card to add two credits to your victory purse."],
	"orange": ["Fox", "An eight can take a loose eight and a three and five together. Wide Net counts all three table cards, even with cards left over."],
	"yellow": ["Sunburst", "An eight can take a three and a five. Clear the cloth for a sweep. Leaving one loose card still qualifies Last One Out."],
	"green": ["Herbarium", "Plan two captures ahead. If a trail is unavoidable, trailing a Bridge card only takes one step off your streak."],
	"blue": ["Flying fish", "Holding a three and an eight? Put the three on a loose five to build eight. Take your own build with the eight if it survives."],
	"indigo": ["Star chart", "After taking a queen with a queen, look for a numeral capture. Court Relay cares which card you play on each capture."],
	"violet": ["Violets", "Use a three to take a loose ace and two together. That little catch advances Small Favors, even on a crowded table."],
	"black": ["Black swan", "A plain ten can collect the ten of diamonds. If both Cassinos are gone, two spades in one catch still qualify High Stakes."],
	"white": ["Blue porcelain", "A heart eight taking a club three and a diamond five makes three suits. The card you play supplies the third colour."],
	"secret": ["Serpent", "Build before you strike. The first capture after a build advances Behind the Felt, even if somebody stole the build itself."],
}
const AGENDAS = {
	"standard": ["Straight Count", "Take one loose matching rank in %d captures", 4],
	"red": ["Pay the Tab", "Make %d captures", 9],
	"orange": ["Haul the Lot", "Take 3+ table cards in %d captures", 3],
	"yellow": ["Closing Shift", "Sweep the table %d times", 2],
	"green": ["Keep Time", "Make %d captures at streak 3 or higher", 3],
	"blue": ["Build to Last", "Capture %d of your own builds", 2],
	"indigo": ["Change Partners", "Alternate face and numeral captures %d times", 3],
	"violet": ["Small Favors", "Take an ace and a two together %d times", 2],
	"black": ["The Good Silver", "Take Big or Little Cassino %d times", 2],
	"white": ["Full Spectrum", "Capture 3+ suits together %d times", 3],
	"secret": ["Behind the Felt", "Follow a build with a capture %d times", 2],
}
# Order: starter special, venue print, Echo print, Phantom print, Masterwork.
const FAMILIES = {
	"standard": ["rulebook", "caliper", "impression", "rulebook", "caliper"],
	"red": ["till", "ledger", "payback", "till", "ledger"],
	"orange": ["cargo", "depot", "freight", "cargo", "depot"],
	"yellow": ["afterglow", "broom", "closeout", "afterglow", "broom"],
	"green": ["bridge", "cadence", "coda", "coda", "cadence"],
	"blue": ["draft", "keystone", "scaffold", "salvage", "keystone"],
	"indigo": ["royal", "relay", "page", "royal", "relay"],
	"violet": ["seed", "cradle", "pair", "pair", "cradle"],
	"black": ["commission", "collateral", "jackpot", "jackpot", "commission"],
	"white": ["facets", "palette", "spectrum", "spectrum", "palette"],
	"secret": ["trap", "reverse", "witness", "trap", "witness"],
}
const FAMILY_TEXT = {
	"rulebook": "+12 base when taking one loose matching rank.",
	"caliper": "×1.35 when taking one loose matching rank.",
	"impression": "+20 base when this card plays a loose rank match.",
	"till": "Add 2 to the victory purse when you play this card in a capture.",
	"ledger": "+1 base per 3 credits in your wallet, up to +30.",
	"payback": "+30 base if your previous move was a trail.",
	"cargo": "×1.12 for each table card you take beyond the first.",
	"depot": "+3 base per 2 cards already in your capture pile.",
	"freight": "+22 base when taken from the table.",
	"afterglow": "+24 base after your first sweep this deal.",
	"broom": "×1.55 if this capture sweeps.",
	"closeout": "+24 base when taking the last table item.",
	"bridge": "Trailing this card reduces your streak by one. If captured, +0.10 multiplier.",
	"cadence": "+0.16 multiplier per earlier capture in the streak, up to +0.80.",
	"coda": "×1.65 at streak 4 or higher.",
	"draft": "Playing this card into a build banks +26 base for your next capture. When captured, +12 base.",
	"keystone": "×1.65 when you take your own build.",
	"scaffold": "+20 base per build in this capture.",
	"salvage": "×1.8 when you steal a rival's build.",
	"royal": "+26 base when played as the capturing face card.",
	"relay": "×1.55 when alternating face and numeral captures.",
	"page": "+18 base on a numeral capture after a face capture.",
	"seed": "+6 base per ace or two already in your capture pile.",
	"cradle": "+0.15 multiplier per ace or two you keep in hand.",
	"pair": "×1.7 if the capture includes both an ace and a two.",
	"commission": "Add 3 to the victory purse when Big or Little Cassino is part of the capture.",
	"collateral": "+20 base if neither Cassino is in the capture.",
	"jackpot": "×1.65 when taking Big or Little Cassino.",
	"facets": "+9 base per different suit in the capture.",
	"palette": "+0.12 multiplier per different suit you keep in hand.",
	"spectrum": "×1.75 if the capture includes all four suits.",
	"trap": "Playing this card into a build banks +32 base. ×1.45 if captured in a sweep.",
	"reverse": "×1.6 on your first capture after you build.",
	"witness": "+28 base when the last rival move was a capture.",
}
const VENUES = {
	"cellar": ["House Pour", "+18 base when you play the house suit %s."],
	"boiler": ["Pressure Gauge", "+24 base when you play rank %s or take a build."],
	"billiards": ["Called Pocket", "×1.45 when you take exactly %d table cards."],
	"lock-in": ["One Last Round", "+55 base on your first sweep."],
	"speakeasy": ["Password", "+23 base when you take a card of the password rank %s."],
	"jazz": ["On the Beat", "×1.45 on every %dth capture, including after a trail."],
	"carriage": ["Night Express", "×1.4 after the stock drops to %d cards or fewer."],
	"salon": ["Borrowed Spotlight", "×1.45 when you capture a build from a rival."],
	"casino": ["Floor Jackpot", "×1.8 when the featured card %s joins your capture."],
	"penthouse": ["City Lights", "+12 base per suit when you capture at least three suits."],
	"vault": ["Cash Drawer", "+3 credits and +18 base when you take a Cassino."],
	"scarlet_ring": ["The Count", "+16 base when you take one loose card of the rank you played."],
	"host": ["The House Key", "×1.55 when you capture after building on your previous turn."],
}

static func augment(deck: Dictionary) -> void:
	var families: Array = FAMILIES[deck.id]
	for index in range(deck.starters.size()):
		if index % 2 == 0:
			_attach(deck.variants[deck.starters[index]], families[0])
	for level in range(1, 13):
		for index in range(3):
			_attach(deck.variants[deck.rewards[level][index]], families[index + 1])
		var masterwork: Dictionary = deck.variants[deck.masterworks[level]]
		_attach(masterwork, families[4])
		if level % 4 == 0:
			masterwork.arrival = 16
			masterwork.text += " · When dealt to your hand, bank +16 base for your next capture."

static func _attach(variant: Dictionary, family: String) -> void:
	variant.family = family
	variant.text = variant.text.replace("Echo seal repeats base on a sweep", "Echo seal scores this card twice on a sweep")
	variant.text += " · " + family.capitalize() + " — " + FAMILY_TEXT[family]

static func roll(venue: String, rng: RandomNumberGenerator) -> Dictionary:
	var modifier := {"title": VENUES[venue][0], "text": VENUES[venue][1]}
	match venue:
		"cellar":
			modifier.suit = Rules.SUITS[rng.randi_range(0, 3)]
			modifier.text %= modifier.suit
		"boiler", "speakeasy":
			modifier.rank = rng.randi_range(3, 10)
			modifier.text %= Rules.RANKS[modifier.rank]
		"casino":
			modifier.suit = Rules.SUITS[rng.randi_range(0, 3)]
			modifier.rank = rng.randi_range(1, 13)
			modifier.text %= Rules.RANKS[modifier.rank] + modifier.suit
		"billiards", "jazz":
			modifier.step = rng.randi_range(2, 3)
			modifier.text %= modifier.step
		"carriage":
			modifier.step = [8, 12, 16][rng.randi_range(0, 2)]
			modifier.text %= modifier.step
	return modifier

static func suit_count(cards: Array) -> int:
	var found := {}
	for card in cards:
		found[card.suit] = true
	return found.size()

static func agenda_met(color: String, move: Dictionary, context: Dictionary) -> bool:
	var cards: Array = context.cards
	match color:
		"standard": return Rules.straight_match(move)
		"orange": return cards.size() >= 4
		"yellow": return context.sweep
		"green": return context.streak >= 3
		"blue": return context.own_build
		"indigo": return context.relay
		"violet": return context.pair
		"black": return context.cassino
		"white": return context.suits >= 3
		"secret": return context.previous_move == "build" and move.type == "capture"
	return true

static func card_score(family: String, card: Dictionary, ctx: Dictionary, tally: Dictionary) -> bool:
	var before := [tally.base, tally.add, tally.factor, tally.credits]
	match family:
		"rulebook": tally.base += 12 if ctx.get("straight_match",false) else 0
		"caliper": tally.factor *= 1.35 if ctx.get("straight_match",false) else 1.0
		"impression": tally.base += 20 if ctx.get("straight_match",false) and ctx.played.id == card.id else 0
		"till": tally.credits += 2 if ctx.played.id == card.id else 0
		"ledger": tally.base += mini(30, floori(ctx.wallet / 3.0))
		"payback": tally.base += 30 if ctx.previous_move == "trail" else 0
		"cargo": tally.factor *= pow(1.12, maxi(0, ctx.cards.size() - 2))
		"depot": tally.base += floori(1.5 * ctx.pile.size())
		"freight": tally.base += 22 if ctx.played.id != card.id else 0
		"afterglow": tally.base += 24 if ctx.prior_sweeps > 0 else 0
		"broom": tally.factor *= 1.55 if ctx.sweep else 1.0
		"closeout": tally.base += 24 if ctx.sweep and ctx.items.size() == 1 else 0
		"bridge": tally.add += .10
		"cadence": tally.add += minf(.8, .16 * (ctx.streak - 1))
		"coda": tally.factor *= 1.65 if ctx.streak >= 4 else 1.0
		"draft": tally.base += 12
		"keystone": tally.factor *= 1.65 if ctx.own_build else 1.0
		"scaffold": tally.base += 20 * ctx.builds
		"salvage": tally.factor *= 1.8 if ctx.rival_build else 1.0
		"royal": tally.base += 26 if ctx.played.id == card.id and card.rank > 10 else 0
		"relay": tally.factor *= 1.55 if ctx.relay else 1.0
		"page": tally.base += 18 if ctx.relay and ctx.played.rank <= 10 else 0
		"seed": tally.base += 6 * ctx.pile.filter(func(entry): return entry.rank <= 2).size()
		"cradle": tally.add += .15 * ctx.held.filter(func(entry): return entry.rank <= 2).size()
		"pair": tally.factor *= 1.7 if ctx.pair else 1.0
		"commission": tally.credits += 3 if ctx.cassino else 0
		"collateral": tally.base += 20 if not ctx.cassino else 0
		"jackpot": tally.factor *= 1.65 if ctx.cassino else 1.0
		"facets": tally.base += 9 * ctx.suits
		"palette": tally.add += .12 * suit_count(ctx.held)
		"spectrum": tally.factor *= 1.75 if ctx.suits == 4 else 1.0
		"trap": tally.factor *= 1.45 if ctx.sweep else 1.0
		"crown": tally.factor *= 1.45 if ctx.remaining <= 1 else 1.0
		"chameleon": tally.factor *= 1.45 if not ctx.previous_suit.is_empty() and ctx.played.suit != ctx.previous_suit else 1.0
		"sequence": tally.factor *= 1.55 if ctx.streak >= 3 else 1.0
		"reverse": tally.factor *= 1.6 if ctx.previous_move == "build" else 1.0
		"witness": tally.base += 28 if ctx.last_rival == "capture" else 0
	if before != [tally.base, tally.add, tally.factor, tally.credits]: return true
	if not "/boss-" in str(card.get("variant","")): return false
	var secondary := false
	match family:
		"closeout": secondary = ctx.items.size() == 1
		"cargo": secondary = ctx.cards.any(func(c): return c.suit == "♠")
		"broom": secondary = ctx.remaining <= 2
		"crown": secondary = ctx.remaining == 2
		"salvage": secondary = ctx.last_rival == "trail"
		"scaffold": secondary = ctx.items.any(func(item): return item.rank == ctx.played.rank)
		"sequence": secondary = ctx.streak == 2
	if secondary: tally.base += 6
	return secondary

static func venue_score(id: String, passive: Dictionary, ctx: Dictionary, tally: Dictionary) -> bool:
	var before := [tally.base, tally.factor, tally.credits]
	match id:
		"scarlet_ring": tally.base += 16 if ctx.get("straight_match",false) else 0
		"cellar": tally.base += 18 if ctx.played.suit == passive.suit else 0
		"boiler": tally.base += 24 if ctx.played.rank == passive.rank or ctx.builds > 0 else 0
		"billiards": tally.factor *= 1.45 if ctx.cards.size() - 1 == passive.step else 1.0
		"lock-in": tally.base += 55 if ctx.sweep and ctx.prior_sweeps == 0 else 0
		"speakeasy": tally.base += 23 if ctx.cards.slice(1).any(func(card): return card.rank == passive.rank) else 0
		"jazz": tally.factor *= 1.45 if int(ctx.captures) % int(passive.step) == 0 else 1.0
		"carriage": tally.factor *= 1.4 if ctx.stock <= passive.step else 1.0
		"salon": tally.factor *= 1.45 if ctx.rival_build else 1.0
		"casino": tally.factor *= 1.8 if ctx.cards.any(func(card): return card.rank == passive.rank and card.suit == passive.suit) else 1.0
		"penthouse": tally.base += 12 * ctx.suits if ctx.suits >= 3 else 0
		"vault":
			if ctx.cassino:
				tally.credits += 3
				tally.base += 18
		"host": tally.factor *= 1.55 if ctx.previous_move == "build" else 1.0
	return before != [tally.base, tally.factor, tally.credits]
