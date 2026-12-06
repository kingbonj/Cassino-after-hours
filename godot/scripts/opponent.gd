class_name CassinoOpponent
extends RefCounted

const Rules = preload("res://scripts/rules.gd")
const Memory = preload("res://scripts/rival_memory.gd")
const Bosses = preload("res://scripts/boss_decks.gd")
const STYLE_SKILL := {
	"collector":.38,"keeper":.43,"sweeper":.50,"builder":.55,
	"suit":.53,"poacher":.60,"hunter":.64,"controller":.66
}

static func base_skill(player: Dictionary) -> float:
	return clampf(float(player.get("skill",STYLE_SKILL.get(player.get("style",""),.48))),0,1)

static func skill(player: Dictionary) -> float:
	return clampf(float(player.get("opponent_skill",base_skill(player))),0,1)

static func choose(table: Array, player: Dictionary, bonus := Callable(), allow_mistakes := false) -> Dictionary:
	var best := {}
	var best_score := -INF
	var ability := skill(player)
	var noticed := {}
	var noticed_score := -INF
	var judgement := RandomNumberGenerator.new() if allow_mistakes else null
	var clutter := clampf((table.size() - 4) * .025,0,.20)
	if allow_mistakes:
		# Same observations give the same decision when a hand is reloaded.
		# Neither the stock nor another seat's hand participates.
		judgement.seed = hash([player.get("name",""),player.seat,
			player.hand.map(func(card): return card.id),
			table.map(func(item): return [item.id,item.rank,item.get("owner",-1)]),
			player.get("pile",[]).size()])
	for card in player.hand:
		# A player may dwell on one card and overlook a combination with
		# another. One judgement per held card keeps it stable across all
		# the different ways of enumerating a capture.
		var attention := ability
		var preference := 0.0
		if allow_mistakes:
			attention += judgement.randf_range(-.43,.32)
			var latitude := lerpf(2.8,1.4,ability)
			preference = judgement.randf_range(-latitude,latitude)
		var selections := [[]]
		for item in table:
			selections.append([item])
		var courts: int = player.get("house", {}).get("courts", 0)
		if card.rank <= 10 or courts != 0:
			var pool := table.filter(func(item): return item.rank <= 10 or courts == 2 or item.rank == card.rank or (courts == 1 and Rules.joker_free(card)))
			pool.sort_custom(func(a, b): return abs(a.rank - card.rank) < abs(b.rank - card.rank))
			pool = pool.slice(0, 9)
			for bits in range(1, 1 << pool.size()):
				if (bits & (bits - 1)) == 0:
					continue
				var selection := []
				for index in range(pool.size()):
					if bits & (1 << index):
						selection.append(pool[index])
				selections.append(selection)
		for selection in selections:
			for move in Rules.moves(table, player, card, selection):
				var rating := value(player, move)
				if bonus.is_valid():
					rating += float(bonus.call(move))
				if rating > best_score:
					best = move
					best_score = rating
				if allow_mistakes and rating + preference > noticed_score and sees_move(player,move,attention,clutter):
					noticed = move
					noticed_score = rating + preference
	return noticed if not noticed.is_empty() else best

static func sees_move(player: Dictionary, move: Dictionary, attention: float, clutter: float) -> bool:
	if move.type == "trail": return true
	var tactics: Dictionary = player.get("drink_tactics",{})
	attention -= .40 * (1.0-float(tactics.get("memory",1.0)))
	var style: String = player.get("style", "")
	if move.type == "build":
		var familiarity := .21 if style == "builder" else 0.0
		var invitation := maxf(0.0,float(tactics.get("build",0.0))) * .032
		return attention + familiarity + invitation >= .38 + .10 * maxi(0,move.items.size()-1) + clutter
	if move.items.size() <= 1: return true
	var rank: int = move.card.rank
	var ace_high: bool = rank == 1 and player.get("house",{}).get("high_ace",false)
	var addends := 0
	for item in move.items:
		if item.rank != rank and not (ace_high and item.rank == 14): addends += 1
	if addends == 0: return true
	var sweep_focus := .09 if style == "sweeper" and move.remaining.is_empty() else 0.0
	return attention + sweep_focus >= .33 + .23 * (addends - 2) + clutter

static func feeds_rival_build(player: Dictionary, move: Dictionary) -> bool:
	var rank: int = move.card.rank
	for build in move.remaining:
		if not build.has("cards") or build.owner == player.seat: continue
		if player.has("team") and build.owner % 2 == player.team: continue
		if rank == build.rank or (rank == 1 and build.rank == 14 and player.get("house",{}).get("high_ace",false)):
			return true
		# A declared build makes its claiming rank public. Only look for a
		# straightforward pair with a loose card already visible.
		if move.remaining.any(func(item): return not item.has("cards") and item.rank + rank == build.rank):
			return true
	return false

static func value(player: Dictionary, move: Dictionary) -> float:
	var rank: int = move.card.rank
	var style: String = player.get("style", "")
	var taken := Rules.cards_in(move.items)
	var drinks: Dictionary = player.get("drink_tactics", {})
	var caution := float(drinks.get("memory",1.0))
	var pressure: float = Memory.pressure(player, move, taken) * caution + Bosses.preference(player, move, [move.card] + taken)
	var ability := skill(player)
	var recollection: Dictionary = player.get("recalled_hand",{})
	if not recollection.is_empty():
		var keep_rank: int = recollection.face.rank if recollection.human_took else recollection.card.rank
		if move.type == "trail" and move.card.rank == keep_rank:
			pressure -= 0.65
		elif move.type == "capture" and taken.any(func(c): return c.rank == recollection.face.rank):
			pressure += 0.65
	if move.type == "capture":
		if move.remaining.is_empty(): pressure += ability * 4.4
		# A lone loose card might be swept. This is a risk even when no
		# particular player has shown that rank.
		elif move.remaining.size() == 1 and not move.remaining[0].has("cards"):
			pressure -= ability * (1.2 + Rules.special(move.remaining[0]) * .75)
	elif move.type == "trail":
		if player.hand.any(func(c): return c.id != move.card.id and c.rank == rank): pressure += ability * .9
		if move.remaining.any(func(c): return not c.has("cards") and c.rank == rank): pressure -= caution * ability * 2.0
		if feeds_rival_build(player,move): pressure -= caution * (2.2 + ability * 4.2)
	if move.type in ["capture", "build"]:
		pressure += drinks.get(move.type, 0.0)
	var scoring: String = player.get("house",{}).get("scoring","classic")
	var majority_suit := "♦" if scoring == "diamond" else "♠"
	var weight := 0.0
	for card in taken:
		weight += 1 + Rules.capture_points(card,scoring) * 3 + (.4 if card.suit == majority_suit else 0.0)
	match move.type:
		"trail":
			return -4.0 * Rules.capture_points(move.card,scoring) - rank / 20.0 + pressure
		"build":
			return minf(8, weight / 2) - Rules.capture_points(move.card,scoring) + (8 + taken.size() * .7 if style == "builder" else 0.0) + pressure
	var score: float = 5 + weight + Rules.capture_points(move.card,scoring) * 3
	if drinks.has("special_interest"):
		var specials := Rules.special(move.card)
		for card in taken:
			specials += Rules.special(card)
		score += specials * float(drinks.special_interest)
	if player.has("team") and move.items.any(func(item):
		return item.has("owner") and item.owner != player.seat and item.owner % 2 == player.team):
		score -= 12.0
	match style:
		"sweeper": score += 7 if move.remaining.is_empty() else 0
		"collector": score += taken.size() * 1.2
		"keeper": score += 5 if rank > 10 else 0
		"builder": score += 7 if move.items.any(func(item): return item.get("owner", -1) == player.seat) else 0
		"poacher": score += 8 if move.items.any(func(item): return item.has("cards") and item.owner != player.seat) else 0
		"suit": score += 2 * ([move.card] + taken).filter(func(card): return card.suit == "♠").size()
		"hunter": score += 7 * ([move.card] + taken).filter(func(card): return CassinoRules.scoring_id(card) in ["♦10", "♠2"]).size()
		"controller": score += maxi(0, 4 - move.remaining.size()) * 2
	return score + pressure
