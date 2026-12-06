extends RefCounted

const Rules = preload("res://scripts/rules.gd")
# Printed-card points on a full deck before sweeps, majorities and special sets.
const STANDARD_CARD_POINTS := {"classic":7,"spade":21,"diamond":1}

# Bounds concern first place in the card game. Public qualification and prize
# conditions are settled separately. No estimate of how an opponent will play.
static func events(game) -> Dictionary:
	var state: Dictionary = game.state
	if not state.get("result","").is_empty() or state.get("practice",false): return {}
	var players: Array = state.get("players",[])
	if players.size() < 2 or not state.get("deck") is Array or not state.get("table") is Array: return {}
	if not state.has("sweep_scoring") or (game.is_classic() and not state.has_all(["count","level","goal","totals"])): return {}
	for i in players.size():
		var player = players[i]
		if not player is Dictionary or player.get("seat",-1) != i or not player.has("sweeps"): return {}
		if not player.get("pile") is Array or not player.get("hand") is Array: return {}
	var house: Dictionary = state.get("house",{})
	var duel: Dictionary = state.get("visitor_duel",{})
	var race: bool = (game.is_classic() and game.target_race()) or duel.has("variant")
	if race and house.get("claims",false): return {} # A voluntary false claim can still forfeit.
	var mode: String = house.get("scoring","classic")
	var suit := "♦" if mode == "diamond" else "♠"
	var sides: Array = []
	var members: Array[int] = []
	var turns_left: Array[int] = []
	var amounts: Array[int] = []
	var remaining_plays: int = state.deck.size()
	for seat in players:
		var side: int = seat.get("team",seat.seat)
		if side < 0 or side > sides.size(): return {}
		if side == sides.size():
			sides.append({"seat":side,"pile":[],"sweeps":0,"fed_point":0,"pack_point":0,"charter_points":0})
			members.append(0)
			turns_left.append(state.deck.size())
		var row: Dictionary = sides[side]
		members[side] += 1
		turns_left[side] += seat.hand.size()
		row.pile.append_array(seat.pile)
		row.sweeps += seat.sweeps
		row.fed_point += 0 if game.partnerships() else int(seat.get("fed_point",0))
		row.pack_point += seat.get("pack_point",0)
		row.charter_points += seat.get("charter_points",0)
		remaining_plays += seat.hand.size()
	if remaining_plays == 0: return {}
	# Count stock and hands by size. The only cards whose faces enter the
	# estimate are captures that the table already saw.
	var unclaimed_count := Rules.cards_in(state.table).size() + remaining_plays
	var captured_points := 0
	var captured_suit := 0
	var captured_jokers := 0
	for row in sides:
		for card: Dictionary in row.pile:
			if card.has("joker"):
				captured_jokers += 1
			else:
				captured_points += Rules.capture_points(card,mode)
				captured_suit += int(card.suit == suit)
	var total_jokers: int = house.get("joker_count",state.get("stock_jokers",3))
	var wilds := maxi(0,total_jokers-captured_jokers)
	var ordinary_suit := 10 if house.get("short_deck",false) else 13
	var extra_suit := mini(unclaimed_count,maxi(0,ordinary_suit-captured_suit)+wilds)
	var limit_per_card := 1 if mode == "diamond" else 2
	var remaining_points := maxi(0,int(STANDARD_CARD_POINTS.get(mode,7))-captured_points)
	var extra_points := mini(unclaimed_count*limit_per_card,remaining_points+wilds*limit_per_card)
	if house.get("campaign_deck","") != "":
		# Any unclaimed card could be a one-point edition.
		extra_points += unclaimed_count
	var extra_deals := 0
	if game.is_classic() and not race:
		extra_deals = maxi(0,int(house.get("deals",3))-int(state.level))
	elif duel.has("friendly"): extra_deals = maxi(0,int(duel.friendly.get("deals",1))-int(duel.get("round",1)))
	elif duel.get("restricted",false): extra_deals = maxi(0,int(duel.get("deals",3))-int(duel.get("round",1)))
	var totals: Array = state.get("totals",[]) if game.is_classic() or duel.has("friendly") or duel.has("variant") else []
	if duel.has("room") and not duel.has("friendly"): totals = [int(duel.get("margin",0)),0]
	var secret: bool = game.secret_power()
	var pack: Dictionary = state.get("custom_pack",{})
	var future_max := future_ceiling(mode,house,state.sweep_scoring,pack,secret) * extra_deals
	Rules.score_deal(sides,state.sweep_scoring,house)
	for row in sides: amounts.append(row.pile.filter(func(card): return card.suit == suit).size())
	var floors: Array[int] = []
	var ceilings: Array[int] = []
	for row in sides:
		var side: int = row.seat
		var most_other_cards := 0
		var most_other_suits := 0
		for other in sides:
			if other.seat == side: continue
			most_other_cards = maxi(most_other_cards,other.pile.size())
			most_other_suits = maxi(most_other_suits,amounts[other.seat])
		# Banked captures cannot move. Give every unclaimed point to this
		# side for its ceiling, and to the strongest opponent for its floor.
		var base: int = row.points - row.score_parts.cards
		if mode != "spade": base -= row.score_parts.spades
		if totals.size() > side: base += totals[side]
		var low := base
		var high := base + extra_points + future_max
		if side == 0 and not row.fed_point: high += 1 # The first play can consume a well-fed bonus.
		var card_bonus := 1 if mode == "diamond" else 3
		if row.pile.size() > most_other_cards + unclaimed_count: low += card_bonus
		if row.pile.size() + unclaimed_count > most_other_cards: high += card_bonus
		if mode != "spade":
			if amounts[side] > most_other_suits + extra_suit: low += 1
			if amounts[side] + extra_suit > most_other_suits: high += 1
		if mode == "diamond":
			for rank in [1,6,7]:
				var captured := (row.pile as Array).filter(func(c): return c.rank == rank).size()
				if captured < 4 and captured + unclaimed_count >= 4: high += 2
		if state.sweep_scoring: high += turns_left[side]
		if not pack.is_empty(): high += members[side] - int(row.pack_point)
		if secret and side == 0: high += 3 * turns_left[side]
		floors.append(low)
		ceilings.append(high)
	var result := {}
	for row in sides:
		var side: int = row.seat
		var rival_floor := -2147483648
		var rival_ceiling := -2147483648
		for i in sides.size():
			if i != side:
				rival_floor = maxi(rival_floor,floors[i])
				rival_ceiling = maxi(rival_ceiling,ceilings[i])
		var secured := floors[side] > rival_ceiling
		var eliminated := ceilings[side] < rival_floor
		# A tie can extend an open-ended series. Live pegging can award a
		# rival the match before the remaining cards are counted.
		if race:
			if not secured or floors[side] < int(state.goal): continue
			if house.get("live",false) and rival_ceiling >= int(state.goal): continue
			for player in players:
				result[player.seat] = "clinched" if player.get("team",player.seat) == side else "eliminated"
			return result
		# At the last Observatory tables the human needs a two-point win.
		if duel.get("tide",0) == 3 and duel.get("round_index",0) >= 3:
			if side == 0: secured = floors[side] >= rival_ceiling+2
			else: eliminated = ceilings[side]+2 <= rival_floor
		if secured or eliminated:
			for player in players:
				if player.get("team",player.seat) == side: result[player.seat] = "clinched" if secured else "eliminated"
	return result

static func event(game, seat: int) -> String:
	return events(game).get(seat,"")

static func future_ceiling(mode: String, house: Dictionary, sweeps: bool, pack: Dictionary, secret: bool) -> int:
	var jokers: int = house.get("joker_count",3) # Older saves may omit the campaign award count.
	var cards := (40 if house.get("short_deck",false) else 52) + jokers
	var available := 9 if mode == "diamond" else 24 if mode == "spade" else 11
	available += jokers * 2
	if sweeps: available += cards
	if not pack.is_empty(): available += pack.get("equipped",{}).size() + 2
	if secret: available += 3 * cards
	return available + 1 # The human may enter a later deal well fed.
