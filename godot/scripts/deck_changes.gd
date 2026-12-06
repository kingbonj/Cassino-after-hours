extends RefCounted

# The equipped map is the permanent 52-card deck. Owned also records retired cards
# so existing careers can still barter them, without reinstalling them.
static func ledger(wallet: Dictionary, variants := {}) -> Dictionary:
	if not wallet.has("deck_changes"):
		var used := {}
		for id in wallet.owned:
			used[id] = true
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		wallet.deck_changes = {"used":used, "queue":[], "serial":0, "seed":rng.randi(), "moves":{}}
		# Keep an old deck exactly as worn. Give its owner a final choice from the binder.
		var loose: Array = wallet.owned.filter(func(id): return variants.has(id) and id not in wallet.equipped.values())
		if not loose.is_empty():
			var ids := loose.slice(0,2)
			push(wallet.deck_changes, "Your saved collection", ids)
	wallet.deck_changes.get_or_add("points",0)
	wallet.deck_changes.get_or_add("tiers",{})
	return wallet.deck_changes

static func push(book: Dictionary, reason: String, ids: Array) -> void:
	book.serial += 1
	book.queue.append({"number":book.serial, "source":reason, "ids":ids})
	for id in ids:
		book.used[id] = true

static func available(wallet: Dictionary, id: String) -> bool:
	return not id.is_empty() and not ledger(wallet).used.has(id)

static func award(game, candidates: Array, reason: String, preferred := "") -> Array:
	var wallet: Dictionary = game.progress(game.state.color)
	var book := ledger(wallet, game.color(game.state.color).variants)
	var pool := []
	for id in candidates:
		if not book.used.has(id) and not pool.has(id):
			pool.append(id)
	var picks := []
	if available(wallet,preferred):
		picks.append(preferred)
		pool.erase(preferred)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(book.seed) + int(book.serial) * 7919
	while picks.size() < 2 and not pool.is_empty():
		picks.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
	if not picks.is_empty():
		push(book, reason, picks)
	return picks

static func pending(game, allow_rebind := false) -> Dictionary:
	if game.state.is_empty() or game.is_classic() or game.state.get("practice", false):
		return {}
	if game.Ladder.active(game) and not game.Ladder.may_upgrade(game): return {}
	var wallet: Dictionary = game.progress(game.state.color)
	var book := ledger(wallet, game.color(game.state.color).variants)
	if book.queue.is_empty() and wallet.rebinds > 0 and not wallet.equipped.is_empty() and (allow_rebind or not game.Ladder.active(game)):
		# Each ticket fixes a pair of transformations. Reopening never rerolls it.
		var sources: Array = wallet.equipped.keys()
		var serial: int = book.serial + 1
		var rng := RandomNumberGenerator.new()
		rng.seed = int(book.seed) + serial * 7919
		var from: String = sources[rng.randi_range(0,sources.size()-1)]
		var id: String = wallet.equipped[from]
		var slots := []
		for suit in game.Rules.SUITS:
			for rank in range(1,14):
				var to: String = suit + str(rank)
				if not wallet.equipped.has(to) and not book.moves.has(id + "/" + to):
					slots.append(to)
		if slots.size() >= 2:
			var targets := []
			for i in 2:
				targets.append(slots.pop_at(rng.randi_range(0,slots.size()-1)))
			book.serial = serial
			book.queue.append({"source":"Earned transmutation", "number":serial, "from":from, "id":id, "targets":targets})
			wallet.rebinds -= 1
	if book.queue.is_empty():
		return {}
	var offer: Dictionary = book.queue.front()
	if offer.has("choices"):
		return {"number":offer.number,"source":offer.source,"choices":offer.choices.duplicate(true)}
	var choices := []
	if offer.has("targets"):
		for target in offer.targets:
			choices.append({"kind":"Transmute", "from":offer.from, "slot":target, "id":offer.id})
	else:
		for id in offer.ids:
			var slot: String = game.bound_slot(id)
			choices.append({"kind":"Replace" if wallet.equipped.has(slot) else "Upgrade", "slot":slot, "id":id})
		if choices.size() == 1:
			# At the end of a reward pool the other offer puts the same ability on a different face.
			var suit: String = game.Rules.SUITS[(game.Rules.SUITS.find(choices[0].slot.left(1))+1)%4]
			var alternate: String = suit + choices[0].slot.substr(1)
			choices.append({"kind":"Replace" if wallet.equipped.has(alternate) else "Upgrade","slot":alternate,"id":choices[0].id})
	for choice in choices:
		choice.cost = 0 if offer.get("prepaid",false) else {"Upgrade":3,"Replace":4,"Transmute":5}[choice.kind]
	offer.choices = choices.duplicate(true)
	return {"number":offer.number, "source":offer.source, "choices":choices}

static func affordable(game, offer: Dictionary) -> bool:
	var points: int = ledger(game.progress(game.state.color)).points
	return offer.choices.any(func(card): return card.cost <= points)

static func held_receipt(game, offer: Dictionary) -> String:
	var costs := PackedInt32Array()
	for pick in offer.choices: costs.append(pick.cost)
	costs.sort()
	return "From %s. Both cards are reserved. The cheaper choice costs %d Cassino points. Earn them by winning a campaign match." % [offer.source,costs[0]]

static func apply(game, number: int, index: int) -> bool:
	if game.Ladder.active(game) and game.Ladder.title_offer(game).get("number",-1) != number: return false
	var offer := pending(game)
	if offer.get("number",-1) != number or index < 0 or index >= offer.choices.size():
		return false
	var wallet: Dictionary = game.progress(game.state.color)
	var book := ledger(wallet, game.color(game.state.color).variants)
	var before := {}
	for key in ["owned","equipped","bindings","deck_changes"]:
		before[key] = wallet[key].duplicate(true)
	var choice: Dictionary = offer.choices[index]
	if book.points < choice.cost:
		return false
	book.points -= choice.cost
	if choice.kind == "Transmute":
		wallet.equipped.erase(choice.from)
		for route in offer.choices:
			book.moves[route.id + "/" + route.slot] = true
		book.moves[choice.id + "/" + choice.from] = true
	for other in offer.choices:
		if other.id == choice.id and other.slot != choice.slot:
			book.moves[choice.id + "/" + other.slot] = true
	if offer.source == "Your saved collection":
		for other in offer.choices:
			if other.id != choice.id:
				wallet.owned.erase(other.id)
	wallet.equipped[choice.slot] = choice.id
	wallet.bindings[choice.id] = choice.slot
	if not wallet.owned.has(choice.id):
		wallet.owned.append(choice.id)
	book.queue.pop_front()
	if game.save() == OK:
		return true
	wallet.merge(before,true)
	return false

const TIER_COSTS = [5,9,15,23,34]

static func polish(game, slot: String, expected_tier: int) -> bool:
	if game.is_classic() or game.state.get("practice",false) or game.is_guest_duel():
		return false
	if game.Ladder.active(game) and not game.Ladder.may_upgrade(game): return false
	var wallet: Dictionary = game.progress(game.state.color)
	var book := ledger(wallet)
	var id: String = wallet.equipped.get(slot,"")
	if id.is_empty() or expected_tier < 0 or expected_tier >= TIER_COSTS.size() or expected_tier != book.tiers.get(id,0):
		return false
	var cost: int = TIER_COSTS[expected_tier]
	if book.points < cost:
		return false
	book.tiers[id] = expected_tier + 1
	book.points -= cost
	if game.save() == OK:
		return true
	book.tiers[id] = expected_tier
	book.points += cost
	return false

static func pass_offer(game, number: int, pause_prompts := false) -> bool:
	if game.state.is_empty() or game.is_classic() or game.state.get("practice",false):
		return false
	if game.Ladder.active(game) and game.Ladder.title_offer(game).get("number",-1) != number: return false
	var book := ledger(game.progress(game.state.color))
	# Only the displayed offer can be declined. A second click must never draw a ticket.
	if book.queue.is_empty() or book.queue.front().number != number:
		return false
	var batch: Dictionary = book.queue.pop_front()
	var moves: Dictionary = book.moves.duplicate()
	var was_paused: bool = book.get("prompts_paused",false)
	for target in batch.get("targets",[]):
		book.moves[batch.id + "/" + target] = true
	if pause_prompts: book.prompts_paused = true
	if game.save() == OK:
		return true
	book.queue.push_front(batch)
	book.moves = moves
	book.prompts_paused = was_paused
	return false

static func resume_prompts(game) -> bool:
	var book := ledger(game.progress(game.state.color))
	book.prompts_paused = false
	if game.save() == OK: return true
	book.prompts_paused = true
	return false
