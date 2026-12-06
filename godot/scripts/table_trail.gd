extends RefCounted

const Rules = preload("res://scripts/rules.gd")

static func valuable(card: Dictionary, house: Dictionary) -> bool:
	return Rules.capture_points(card,house.get("scoring","classic")) > 0

# Called after take_turn: refills, skipped empty hands and the active seat
# have already been resolved. Later seats cannot promise the card will remain.
static func pickup(game, card: Dictionary) -> int:
	var state: Dictionary = game.state
	var seat: int = state.turn
	var house: Dictionary = state.get("house",{})
	if seat <= 0 or not state.result.is_empty() or not valuable(card,house): return -1
	if house.get("partners",false) and state.players.size() == 4 and seat % 2 == 0: return -1
	var table: Array = state.table
	var index := table.find_custom(func(item): return item.id == card.id and not item.has("cards"))
	if index < 0: return -1
	var player: Dictionary = state.players[seat]
	for held: Dictionary in player.hand:
		if Rules.joker_free(held):
			for rank in range(1,11 if house.get("short_deck",false) else 14):
				if can_take(table,table[index],player,Rules.joker_as(held,rank,house),house): return seat
		elif can_take(table,table[index],player,held,house):
			return seat
	return -1

static func can_take(table: Array, trailed: Dictionary, player: Dictionary, held: Dictionary, house: Dictionary) -> bool:
	var targets := [held.rank]
	if held.rank == 1 and house.get("high_ace",false): targets.append(14)
	for target: int in targets:
		if target < trailed.rank: continue
		var remaining := table.filter(func(item): return not (item.get("owner",-1) == player.seat and item.rank == target))
		# Single-capture courts cannot take a loose court and a reserved build.
		var court: bool = held.rank > 10 and house.get("courts",0) != 2
		if court and house.get("courts",0) == 0: remaining = table
		if not Rules.reserves(player,held,remaining): continue
		if Rules.capture(held,[trailed],house):
			# For a high ace the reservation must match the declaration used.
			if trailed.rank == target or (target == 14 and trailed.rank == 1): return true
		if court: continue
		# The trailed card must belong to one additive group. Other complete
		# groups may be omitted; matching owned builds can be taken alongside.
		var needed: int = target - trailed.rank
		var sums := 1
		for item in table:
			if item.id == trailed.id or item.has("cards") or item.rank > needed: continue
			sums |= sums << int(item.rank)
			if sums & (1 << needed): return true
	return false
