extends RefCounted

const Rules = preload("res://scripts/rules.gd")
# The observed mean across 1,863 captures was 46.38 before the bonus.
const BAR_SIZE := 47
const MAIN_BARS := 5
const LAP_FACTOR := 1.05
const TIP := "Every 47 meter points fills a bar. Cards, prizes, builds and sweeps count as they land. Each full bar boosts this take. In campaign play, scoring close to the best possible capture, hand or deal, or earning a whole venue target in one take, increases the bonus. The preview includes it."

static func next_mark(laps: int) -> int:
	return (laps + 1) * BAR_SIZE

static func laps_for(value: int) -> int:
	@warning_ignore("integer_division")
	return maxi(0, value) / BAR_SIZE

static func intensity(proximity: float) -> float:
	# Each quarter of the range gains twice as much energy as the preceding quarter.
	return (pow(16.0, clampf(proximity, 0.0, 1.0)) - 1.0) / 15.0

static func peak_factor(proximity: float) -> float:
	# A rare contract bonus only starts above half of the relevant scoring opportunity.
	return 1.0 + .75 * intensity(clampf(2.0 * proximity - 1.0, 0.0, 1.0))

static func factor(laps: int, peak := 1.0) -> float:
	if laps <= 0: return 1.0
	var ordinary := roundi(pow(LAP_FACTOR, mini(laps, MAIN_BARS)) * 100) + maxi(0, laps - MAIN_BARS)
	var peak_share := (1.0 - pow(.5, mini(laps, MAIN_BARS))) / (1.0 - pow(.5, MAIN_BARS))
	return roundi(ordinary * (1.0 + (peak - 1.0) * peak_share)) / 100.0

# Called before the card leaves the hand. Sweeps disabled in house rules and
# an excluded last play still clear the cloth, but add no Cassino sweep point.
static func scoring_sweep(state: Dictionary, move: Dictionary) -> bool:
	if not state.sweep_scoring or not move.remaining.is_empty(): return false
	if state.get("house",{}).get("final_sweep",true) or not state.deck.is_empty(): return true
	for seat: Dictionary in state.players:
		if seat.hand.size() > int(seat.seat == state.turn): return true
	return false

static func diamond_sets(pile: Array) -> Dictionary:
	var counts := {}
	for card: Dictionary in pile:
		if card.rank in [1,6,7]:
			counts[card.rank] = int(counts.get(card.rank,0)) + 1
	return counts

# Direct points earned on this capture. Diamond sets can be completed by cards
# already in the pile; neither majority belongs in the single-capture receipt.
static func captured_points(cards: Array, pile: Array, mode: String) -> int:
	var points := 0
	var counts := diamond_sets(pile) if mode == "diamond" else {}
	for card: Dictionary in cards:
		points += Rules.capture_points(card,mode)
		if mode == "diamond" and card.rank in [1,6,7]:
			counts[card.rank] = int(counts.get(card.rank,0)) + 1
			if counts[card.rank] == 4: points += 2
	return points

static func proximity(state: Dictionary, player: Dictionary, cards: Array, swept: bool, contract_share := 0.0) -> float:
	var house: Dictionary = state.get("house",{})
	var mode: String = house.get("scoring","classic")
	var jokers: int = state.get("stock_jokers",house.get("joker_count",0))
	var spade_game := mode == "spade"
	var diamond_game := mode == "diamond"
	var direct_pool := (21 if spade_game else 7) + jokers * (3 if spade_game else 2)
	# In standard Spade Cassino the three spade courts cannot join a numeric capture.
	var turn_pool := direct_pool - (4 if spade_game and house.get("courts",0) != 2 else 0)
	var gained := captured_points(cards,player.pile,mode) + int(swept)
	var sweep_point := int(state.sweep_scoring)
	var quality := maxf(contract_share,float(gained) / (turn_pool + sweep_point))
	if gained > 0 and not house.get("draw",false):
		var hand_pool: int = direct_pool + int(house.get("hand_size",4)) * sweep_point
		quality = maxf(quality, float(player.get("standard_hand_points",0) + gained) / hand_pool)

	# Only raise the deal's intensity when this play adds points or secures a majority.
	var majority_suit := "♦" if diamond_game else "♠"
	var suit_count := 0
	var new_suit := 0
	for card: Dictionary in player.pile: suit_count += int(card.suit == majority_suit)
	for card: Dictionary in cards: new_suit += int(card.suit == majority_suit)
	var stock: int = (40 if house.get("short_deck",false) else 52) + jokers
	var suit_pool := (10 if diamond_game else 13) + jokers
	var card_prize := 1 if diamond_game else 3
	var won_cards := int((player.pile.size()+cards.size()) * 2 > stock) * card_prize
	var won_suit := int(not spade_game and (suit_count+new_suit)*2 > suit_pool)
	var new_majority: bool = (won_cards > 0 and player.pile.size()*2 <= stock) or (won_suit > 0 and suit_count*2 <= suit_pool)
	if gained == 0 and not new_majority: return clampf(quality,0.0,1.0)
	var players: int = state.players.size()
	var possible_sweeps := ceili(float(stock - 4) / maxi(2,players))
	if not house.get("final_sweep",true) and (stock - 4) % players == 0 and state.dealer == player.seat:
		possible_sweeps -= 1
	var deal_pool := direct_pool + card_prize + int(not spade_game) + sweep_point * possible_sweeps
	var deal := captured_points(player.pile,[],mode) + gained + int(player.sweeps) * sweep_point + won_cards + won_suit
	quality = maxf(quality, float(deal) / deal_pool)

	var totals: Array = state.get("totals",[])
	var seat_index: int = player.seat
	var goal: int = state.get("goal",0)
	var race: bool = not state.get("tournament",false) or house.get("race",false)
	if race and goal > 0 and seat_index < totals.size() and not house.get("partners",false):
		var finish_score := goal if house.get("live",false) else goal - 1 + deal_pool
		quality = maxf(quality,float(int(totals[seat_index]) + deal) / finish_score)
	return clampf(quality,0.0,1.0)

static func credit(entries: Variant, card: int, label: String, amount: int, scope := "") -> int:
	if entries != null and amount > 0:
		var entry := {"card":card,"label":label,"amount":amount}
		if not scope.is_empty(): entry.scope = scope
		entries.append(entry)
	return amount

# 'cards' contains the played card first. The animation takes the table cards
# in their displayed order, closes each build, then turns up the played card.
# Supplying no ledger avoids event allocations during move previews and AI evaluations.
static func value(cards: Array, items: Array, sweep: bool, scoring: String, subtotal := 0, entries: Variant = null, quote := {}) -> int:
	var merit := 0
	var ranks := {}
	var last_in_build := {}
	var index := -1
	var builds := 0
	for item: Dictionary in items:
		if item.has("cards"):
			index += item.cards.size()
			last_in_build[index] = item.cards.size()
		else:
			index += 1
	for i in cards.size():
		var card: Dictionary = cards[(i + 1) % cards.size()]
		merit += credit(entries,i,"Card",10)
		var points := Rules.capture_points(card,scoring)
		if points > 0:
			var prize := ""
			if entries != null:
				prize = Rules.special_name(card) if scoring != "diamond" else "Diamond seven"
				if prize.is_empty(): prize = "Ace" if card.rank == 1 else "Spade"
				if scoring == "spade" and Rules.scoring_id(card) == "♠11": prize = "Jack of spades"
			for point in points:
				var label := "%s · %d/%d" % [prize,point+1,points] if points > 1 and entries != null else prize
				merit += credit(entries,i,label,10)
		if scoring == "classic" and card.suit == "♠": merit += credit(entries,i,"Spade",2)
		var rank: int = card.rank
		ranks[rank] = int(ranks.get(rank,0)) + 1
		if ranks[rank] == 4: merit += credit(entries,i,"Four of a kind",45,"rank")
		if scoring == "diamond" and rank in [1,6,7] and int(quote.get("prior_sets",{}).get(rank,0)) + int(ranks[rank]) == 4:
			for point in 2:
				var label := "Set of %ss · %d/2" % [Rules.RANKS[rank],point+1] if entries != null else ""
				merit += credit(entries,i,label,10)
		if last_in_build.has(i):
			merit += credit(entries,i,"Build taken",6 * int(last_in_build[i]),"build")
			if builds: merit += credit(entries,i,"Build combination",34 * builds,"builds")
			builds += 1
	if sweep: merit += credit(entries,-1,"Sweep",maxi(25,BAR_SIZE-merit),"sweep")
	if entries != null and subtotal > merit:
		# The meter pays the higher of the feat total and contract subtotal. Show
		# only the additional points as each scoring source overtakes the feats.
		var sources: Array = quote.get("meter_sources",[])
		var running: int = quote.get("base",0)
		for source: Dictionary in sources: running -= int(source.amount)
		merit += credit(entries,-1,"Contract base",maxi(0,mini(subtotal,running)-merit))
		for source: Dictionary in sources:
			running += int(source.amount)
			merit += credit(entries,source.card,source.label,maxi(0,mini(subtotal,running)-merit))
		var scaled: int = subtotal - int(quote.get("deck_bonus",0))
		var before_cards: int = quote.get("before_card_factors",scaled)
		merit += credit(entries,-1,"Contract multiplier",maxi(0,mini(scaled,before_cards)-merit))
		for source: Dictionary in quote.get("card_factors",[]):
			merit += credit(entries,source.card,source.label,maxi(0,mini(scaled,source.scaled_total)-merit))
		merit += credit(entries,-1,"Deck bonus",maxi(0,subtotal-merit))
	return maxi(subtotal,merit)
