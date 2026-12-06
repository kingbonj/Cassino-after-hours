class_name CassinoRules
extends RefCounted

static func straight_match(move: Dictionary) -> bool:
	if move.type != "capture" or move.items.size() != 1: return false
	var item: Dictionary = move.items[0]
	return not item.has("cards") and item.rank == move.card.rank

const COURTS = ["Single capture", "Pair and build", "Royal values"]
const SUITS = ["♠", "♥", "♦", "♣"]
const RANKS = ["", "A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A (14)"]

const PRESETS = {
	"Classic": ["Standard deck and end-of-deal scoring. Most cards earns 3, most spades 1, and Cassinos and aces score individually.", {}],
	"Twenty-one Point": ["Race to 21. Points count as earned. A premature victory claim forfeits the game.", {"live":true, "claims":true, "sweeps":true}],
	"Royal": ["Jacks, queens and kings capture and build at 11, 12 and 13. Enable high aces to play an ace as 1 or 14.", {"courts":2}],
	"Spade": ["Race to 61. Each spade earns 1, the jack of spades earns 2. These replace most spades. Most cards scores at deal end.", {"scoring":"spade", "live":true, "goal":61}],
	"Diamond": ["Remove the courts and deal three cards each. Most cards, most diamonds, the seven of diamonds and sweeps score 1 each. All four aces, sixes or sevens score 2 per set. Play to 11.", {"short_deck":true, "hand_size":3, "scoring":"diamond", "sweeps":true, "goal":11, "builds":false}],
	"Draw": ["Heads-up Royal Cassino. After each play, draw one card until the stock runs out. Finish with the cards in hand.", {"draw":true, "courts":2}]
}

static func shuffled_deck(equipped := {}) -> Array:
	var cards := []
	for suit in SUITS:
		for rank in range(1, 14):
			var id: String = suit + str(rank)
			var card := {"id": id, "rank": rank, "suit": suit}
			if equipped.has(id):
				card["variant"] = equipped[id]
			cards.append(card)
	cards.shuffle()
	return cards

# The physical ID stays unique even when two captured cards score as ♦10.
static func scoring_id(card: Dictionary) -> String:
	return card.get("as_card",card.id)

static func joker_free(card: Dictionary) -> bool:
	return card.has("joker") and not card.has("as_card")

static func joker_as(card: Dictionary, rank: int, house: Dictionary) -> Dictionary:
	var suit := "♦" if house.get("scoring","classic") == "diamond" or rank == 10 else "♠"
	var resolved := card.duplicate()
	resolved.merge({"rank":rank,"suit":suit,"as_card":suit+str(rank)},true)
	return resolved

static func joker_table_face(card: Dictionary, house: Dictionary) -> Dictionary:
	var mode: String = house.get("scoring","classic")
	return joker_as(card,7 if mode == "diamond" else 2 if mode == "spade" else 10,house)

static func joker_weight(card: Dictionary, captured: Array, house: Dictionary) -> int:
	var mode: String = house.get("scoring","classic")
	var points := capture_points(card,mode)
	if mode == "diamond" and card.rank in [1,6,7]:
		if captured.filter(func(c): return c.rank == card.rank).size() == 3: points += 2
	return 100 * points + 20 * int(card.suit == ("♦" if mode == "diamond" else "♠")) + card.rank

static func label(item: Dictionary) -> String:
	if joker_free(item): return "Joker"
	return build_label(item) if item.has("cards") else RANKS[item.rank] + item.suit

static func special_name(card: Dictionary) -> String:
	match scoring_id(card):
		"♦10": return "Big Cassino"
		"♠2": return "Little Cassino"
	return ""

static func card_name(card: Dictionary) -> String:
	if joker_free(card): return "Wildcard Joker"
	var ranks := ["", "Ace", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten", "Jack", "Queen", "King"]
	var suits := ["Spades", "Hearts", "Diamonds", "Clubs"]
	var plain := "%s of %s" % [ranks[card.rank], suits[SUITS.find(card.suit)]]
	if card.has("joker"): plain = "Joker as "+plain
	var named := special_name(card)
	return plain if named.is_empty() else "%s (%s)" % [named, plain]

static func spoken_label(item: Dictionary) -> String:
	if item.has("cards"):
		return build_label(item)
	var named := special_name(item)
	return label(item) if named.is_empty() else named

static func build_label(item: Dictionary) -> String:
	return "Build " + RANKS[item.rank] + ("s" if item.get("multiple", false) else "")

static func cards_in(items: Array) -> Array:
	var cards := []
	for item in items:
		cards.append_array(item.cards if item.has("cards") else [item])
	return cards

static func special(card: Dictionary) -> int:
	if scoring_id(card) == "♦10":
		return 2
	return int(card.rank == 1 or scoring_id(card) == "♠2")

static func capture_points(card: Dictionary, mode: String) -> int:
	if mode == "diamond":
		return int(scoring_id(card) == "♦7")
	if mode == "spade" and card.suit == "♠":
		return special(card) + 1 + int(card.rank == 11)
	return special(card)

static func capture(card: Dictionary, items: Array, house := {}) -> bool:
	if items.is_empty():
		return false
	if joker_free(card):
		for rank in range(1,11 if house.get("short_deck",false) else 14):
			if capture(joker_as(card,rank,house),items,house): return true
		return false
	var courts: int = house.get("courts", 0)
	if card.rank > 10 and courts != 2:
		return (courts == 1 or items.size() == 1) and items.all(func(item): return item.rank == card.rank)
	var targets := [card.rank]
	if card.rank == 1 and house.get("high_ace", false):
		targets.append(14)
	for target in targets:
		if items.any(func(item): return item.has("cards") and item.rank != target):
			continue
		if valued_sums(target, items, house):
			return true
	return false

static func valued_sums(target: int, items: Array, house: Dictionary) -> bool:
	if target != 14 or not house.get("high_ace", false):
		return sums(target, items)
	var loose := items.filter(func(item): return item.rank != 1 or item.has("cards"))
	var aces := items.size() - loose.size()
	# A high ace fills one group by itself. Try each possible count of low aces.
	for low in range(aces + 1):
		if loose.is_empty() or sums(target, loose):
			return true
		loose.append({"rank": 1})
	return false

static func sums(rank: int, items: Array) -> bool:
	var values := []
	var total := 0
	for item in items:
		if item.rank > rank:
			return false
		values.append(int(item.rank))
		total += int(item.rank)
	if total % rank != 0:
		return false
	values.sort()
	values.reverse()
	var groups := []
	@warning_ignore("integer_division")
	groups.resize(total / rank)
	groups.fill(0)
	return partition(rank, values, groups, 0)

static func partition(rank: int, values: Array, groups: Array, item: int) -> bool:
	if item == values.size():
		return true
	var tried := {}
	for group in range(groups.size()):
		var count: int = groups[group]
		if tried.has(count) or count + values[item] > rank:
			continue
		tried[count] = true
		groups[group] += values[item]
		if partition(rank, values, groups, item + 1):
			return true
		groups[group] = count
	return false

static func reserves(player: Dictionary, card: Dictionary, remaining: Array) -> bool:
	var missing := {}
	for item in remaining:
		if item.get("owner",-1) != player.seat: continue
		if not player.hand.any(func(other): return other.id != card.id and not joker_free(other) and (other.rank == item.rank or (item.rank == 14 and other.rank == 1 and player.get("house",{}).get("high_ace",false)))):
			missing[item.rank] = true
	if missing.is_empty(): return true
	return player.hand.filter(func(other): return other.id != card.id and joker_free(other)).size() >= missing.size()

static func build_options(player: Dictionary, card: Dictionary, items: Array, house := {}) -> Array:
	var courts: int = house.get("courts", 0)
	if items.is_empty() or not house.get("builds", true) or (card.rank > 10 and courts == 0):
		return []
	var ranks := {}
	for other in player.hand:
		if other.id != card.id and joker_free(other):
			for r in range(1,11 if courts == 0 or house.get("short_deck",false) else 14): ranks[r] = true
			if house.get("high_ace",false): ranks[14] = true
		elif other.id != card.id and (other.rank <= 10 or courts != 0):
			ranks[other.rank] = true
			if other.rank == 1 and house.get("high_ace", false):
				ranks[14] = true
	var result := []
	for rank in ranks:
		if courts == 1 and (rank > 10 or card.rank > 10):
			if rank == card.rank and items.all(func(item): return item.rank == rank):
				result.append({"rank": rank, "cards": [card] + cards_in(items),
					"id": card.id, "owner": player.seat, "multiple": true})
			continue
		var raised := []
		var loose := []
		for item in items:
			if not item.has("cards"):
				loose.append(item)
			elif item.rank != rank:
				raised.append(item)
		if raised.size() > 1:
			continue
		if raised.size() == 1 and (raised[0].multiple or raised[0].rank + card.rank != rank):
			continue
		loose.append({"rank": rank} if not raised.is_empty() else card)
		if not valued_sums(rank, loose, house):
			continue
		var cards := [card] + cards_in(items)
		var total: int = cards.reduce(func(count, part): return count + part.rank, 0)
		result.append({"rank": rank, "cards": cards, "id": card.id, "owner": player.seat,
			"multiple": total > rank or items.any(func(item): return item.get("multiple", false)) or (rank == 14 and total % 14 != 0)})
	return result

static func moves(table: Array, player: Dictionary, card: Dictionary, items: Array) -> Array:
	var house: Dictionary = player.get("house", {})
	if joker_free(card):
		if items.is_empty(): return declared_moves(table,player,joker_table_face(card,house),items,house)
		var captured: Array = player.get("pile",[]) + cards_in(items) if house.get("scoring","classic") == "diamond" else []
		var best := {}
		var weights := {}
		for rank in range(1,11 if house.get("short_deck",false) else 14):
			var face := joker_as(card,rank,house)
			for option in declared_moves(table,player,face,items,house):
				var key: String = option.type if option.type == "capture" else "build"+str(option.build.rank)
				var weight := joker_weight(face,captured,house)
				if weight > weights.get(key,-1):
					best[key] = option
					weights[key] = weight
		return best.values()
	return declared_moves(table,player,card,items,house)

static func declared_moves(table: Array, player: Dictionary, card: Dictionary, items: Array, house: Dictionary) -> Array:
	var remaining := table.filter(func(item): return not items.has(item))
	var result := []
	if reserves(player, card, remaining):
		if capture(card, items, house):
			result.append({"type": "capture", "card": card, "items": items, "remaining": remaining})
		for build in build_options(player, card, items, house):
			if not reserves(player,card,remaining + [build]): continue
			result.append({"type": "build", "card": card, "items": items, "remaining": remaining, "build": build})
	if items.is_empty() and not table.any(func(item): return item.get("owner", -1) == player.seat):
		result.append({"type": "trail", "card": card, "items": items, "remaining": remaining})
	return result

# Both the turn and its preview use the declared build or resolved joker face.
static func table_after(move: Dictionary) -> Array:
	var felt: Array = move.remaining.duplicate()
	match move.type:
		"build": felt.append(move.build)
		"trail": felt.append(move.card)
	return felt

static func score_deal(players: Array, sweeps: bool, house := {}, provisional := false) -> void:
	var mode: String = house.get("scoring", "classic")
	var cards := []
	var spades := []
	var majority_suit := "♦" if mode == "diamond" else "♠"
	var possible_extra_suit: int = house.get("joker_count",0)
	for player in players:
		cards.append(player.pile.size())
		spades.append(player.pile.filter(func(card): return card.suit == majority_suit).size())
		if provisional and possible_extra_suit > 0:
			possible_extra_suit -= player.pile.filter(func(card): return card.has("joker") and card.suit != majority_suit).size()
	for player in players:
		var seat: int = player.seat
		var majority_cards: bool = cards[seat] == cards.max() and cards.count(cards[seat]) == 1
		var majority_spades: bool = spades[seat] == spades.max() and spades.count(spades[seat]) == 1
		var bonus := player.pile.reduce(func(count, card): return count + special(card), 0) as int
		if provisional:
			majority_cards = mode != "spade" and cards[seat] * 2 > ((40 if house.get("short_deck", false) else 52) + house.get("joker_count",0))
			majority_spades = spades[seat] * 2 > ((10 if house.get("short_deck", false) else 13) + possible_extra_suit)
		var suit_points := int(majority_spades)
		if mode == "spade":
			suit_points = spades[seat] + player.pile.filter(func(card): return scoring_id(card) == "♠11").size()
		elif mode == "diamond":
			bonus = player.pile.filter(func(card): return scoring_id(card) == "♦7").size()
			for rank in [1, 6, 7]:
				bonus += 2 * int(player.pile.filter(func(card): return card.rank == rank).size() >= 4)
		if house.get("campaign_deck","") != "":
			bonus += player.pile.filter(func(card): return card.has("variant")).size()
		player.score_parts = {"specials": bonus, "cards": (1 if mode == "diamond" else 3) if majority_cards else 0,
			"spades": suit_points, "sweeps": player.sweeps if sweeps else 0}
		if player.get("pack_point",0): player.score_parts.pack = player.pack_point
		if player.get("fed_point",0): player.score_parts.well_fed = player.fed_point
		if player.get("charter_points",0): player.score_parts.charter = player.charter_points
		var tide_points: int = player.get("tide_points",0)
		if tide_points: player.score_parts.tide_egg = tide_points
		player.points = player.get("fed_point",0) + player.get("charter_points",0) + player.get("pack_point",0) + tide_points + bonus + player.score_parts.cards + suit_points + player.score_parts.sweeps
