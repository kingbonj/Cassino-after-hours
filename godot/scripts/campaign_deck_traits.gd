extends RefCounted

# Campaign bonuses settle separately from the Cassino standings.
const TRAITS := {
	"standard":["First impression","The first capture of a single loose card of the same rank each deal earns 16 campaign points."],
	"red":["Till receipts","Every third capture adds 1 credit to your victory purse, up to the usual purse limit."],
	"orange":["Return freight","Take at least three table cards in one capture to bank 14 campaign points for your next capture. A trail drops the load."],
	"yellow":["Last light","Leave exactly one table card with a capture. If you sweep before a rival captures, earn 22 extra campaign points."],
	"green":["Keep time","Once each deal, your first trail during a capture streak preserves the entire streak."],
	"blue":["Insured build","Your first build to be captured pays 18 campaign points if you collect it or 9 if a rival takes it."],
	"indigo":["Read the court","Alternate a numeral and a court card on successive captures to see a card in the next rival’s hand until they play it."],
	"violet":["Small change","Collect an ace and a two, together or across captures, for 16 campaign points. Each pair starts a fresh count."],
	"black":["Double stake","Collect Big and Little Cassino in the same deal to earn 36 extra campaign points. Either prize can come first."],
	"white":["Four signatures","Capture with a card of each suit across the deal. The fourth different suit pays 24 campaign points and clears the sheet."],
	"secret":["Dead letter","See every rival hand. Your captures earn +3 Cassino points each. Recapture your last trail for 22 campaign points."],
}

static func has_rank(cards: Array, rank: int) -> bool:
	return cards.any(func(card): return card.rank == rank)

static func prize_bits(cards: Array) -> int:
	var bits := 0
	for card in cards:
		if CassinoRules.scoring_id(card) == "♦10": bits |= 1
		elif CassinoRules.scoring_id(card) == "♠2": bits |= 2
	return bits

static func bonus(color: String, book: Dictionary, ctx: Dictionary) -> int:
	match color:
		"standard": return 16 if ctx.get("straight_match",false) and not book.get("printed",false) else 0
		"orange": return 14 if book.get("loaded",false) else 0
		"yellow": return 22 if book.get("lit",false) and ctx.sweep else 0
		"blue": return 18 if ctx.own_build and not book.get("claimed",false) else 0
		"violet":
			var collected := int(book.get("small",0)) | int(has_rank(ctx.cards,1)) | (2 * int(has_rank(ctx.cards,2)))
			return 16 if collected == 3 else 0
		"black":
			return 36 if int(book.get("prizes",0)) != 3 and (int(book.get("prizes",0)) | prize_bits(ctx.cards)) == 3 else 0
		"white":
			var suits: Array = book.get("suits",[])
			return 24 if suits.size() == 3 and ctx.played.suit not in suits else 0
		"secret":
			return 22 if ctx.cards.any(func(card): return card.id == book.get("mark","")) else 0
	return 0

static func captured(state: Dictionary, ctx: Dictionary, points: int) -> void:
	var book: Dictionary = state.get_or_add("deck_trait",{})
	match state.color:
		"standard":
			if points: book.printed = true
		"orange": book.loaded = ctx.cards.size() >= 4
		"yellow": book.lit = ctx.remaining == 1
		"blue":
			if ctx.own_build: book.claimed = true
		"indigo":
			if ctx.relay:
				for rival in state.players.slice(1):
					if not rival.hand.is_empty():
						book.shown = rival.hand[0].id
						break
		"violet":
			book.small = 0 if points else int(book.get("small",0)) | int(has_rank(ctx.cards,1)) | (2 * int(has_rank(ctx.cards,2)))
		"black": book.prizes = int(book.get("prizes",0)) | prize_bits(ctx.cards)
		"white":
			var suits: Array = book.get_or_add("suits",[])
			if points: suits.clear()
			elif not ctx.played.suit in suits: suits.append(ctx.played.suit)
		"secret":
			if points: book.erase("mark")

static func trail(state: Dictionary, card: Dictionary) -> bool:
	var book: Dictionary = state.get_or_add("deck_trait",{})
	match state.color:
		"orange": book.loaded = false
		"secret": book.mark = card.id
		"green":
			if state.streak > 0 and not book.get("rested",false):
				book.rested = true
				return true
	return false

static func rival_play(state: Dictionary, move: Dictionary) -> void:
	var book: Dictionary = state.get_or_add("deck_trait",{})
	if book.get("shown","") == move.card.id: book.erase("shown")
	if move.type != "capture": return
	match state.color:
		"yellow": book.lit = false
		"blue":
			if not book.get("claimed",false) and move.items.any(func(item): return item.get("owner",-1) == 0):
				book.claimed = true
				state.score += 9
				state.combo = "Insured build · +9 campaign points"
		"secret":
			if CassinoRules.cards_in(move.items).any(func(card): return card.id == book.get("mark","")): book.erase("mark")

static func status(state: Dictionary) -> String:
	var book: Dictionary = state.get("deck_trait",{})
	match state.color:
		"standard": return "First impression printed" if book.get("printed",false) else "First loose rank match available"
		"red": return "Victory purse at its limit" if state.get("capture_purse",0) >= 6 else "%d captures to next receipt" % (3 - int(state.get("captures",0)) % 3)
		"orange": return "Freight aboard" if book.get("loaded",false) else "Hold empty"
		"yellow": return "One-card finish set" if book.get("lit",false) else "Leave one on the cloth"
		"green": return "Rest used" if book.get("rested",false) else "One rest available"
		"blue": return "Claim paid" if book.get("claimed",false) else "Build insurance available"
		"indigo":
			if book.has("shown"): return "Exposed card · "+str(book.shown)
			if state.get("previous_rank",0) == 0: return "Take a numeral or court to start"
			return "Next read · capture with a numeral" if state.previous_rank > 10 else "Next read · capture with a court"
		"violet": return ["Looking for an ace and a two","Looking for a two","Looking for an ace"][int(book.get("small",0))]
		"black": return ["Both prizes outstanding","Little Cassino outstanding","Big Cassino outstanding","Double stake paid"][int(book.get("prizes",0))]
		"white": return "Suits filed · "+(" ".join(book.suits) if not book.get("suits",[]).is_empty() else "none")
		"secret": return "Marked card · "+str(book.get("mark","none"))
	return ""

# A custom table has no career purse or campaign target. Each seat can instead
# score one house point per deal by following its pack's style.
const CUSTOM_GOALS := {
	"standard":"Make two single-card captures of a matching loose rank in the same deal.",
	"red":"Make three captures.",
	"orange":"Take three or more table cards, then capture again before you trail.",
	"yellow":"Leave one table card with a capture, then sweep before another seat captures.",
	"green":"Capture, trail once, then capture again.",
	"blue":"Redeem a build you own.",
	"indigo":"Alternate court and numeral on successive captures.",
	"violet":"Collect an ace and a two.",
	"black":"Collect both Big and Little Cassino.",
	"white":"Capture using cards of all four suits.",
	"secret":"Trail a card and recapture it before you trail another.",
}

static func custom_goal(color: String, house: Dictionary) -> String:
	if color == "blue" and not house.get("builds",true): return "Capture a sum using two or more table cards."
	if color == "indigo" and house.get("short_deck",false): return "Alternate red and black on successive captures."
	return CUSTOM_GOALS[color]

static func custom_play(state: Dictionary, seat: Dictionary, move: Dictionary) -> bool:
	var color: String = state.color
	var book: Dictionary = seat.get_or_add("pack_progress",{})
	if move.type == "capture" and color in ["secret","yellow"]:
		for rival in state.players:
			if rival.seat == seat.seat or not rival.has("pack_progress"): continue
			if color == "yellow": rival.pack_progress.lit = false
			elif CassinoRules.cards_in(move.items).any(func(card): return card.id == rival.pack_progress.get("mark","")):
				rival.pack_progress.erase("mark")
	if seat.get("pack_point",0): return false
	var track := {"color":color,"deck_trait":book,"streak":0}
	if move.type == "trail":
		trail(track,move.card)
		if color == "green": book.rested = book.get("last","") == "capture"
		book.last = "trail"
		return false
	if move.type != "capture": return false
	var previous: int = book.get("rank",0)
	var ctx := {"played":move.card,"cards":[move.card] + CassinoRules.cards_in(move.items),
		"remaining":move.remaining.size(),"sweep":move.remaining.is_empty(),
		"own_build":move.items.any(func(item): return item.get("owner",-1) == seat.seat)}
	var earned := false
	match color:
		"standard":
			book.count = book.get("count",0) + int(CassinoRules.straight_match(move))
			earned = book.count == 2
		"red":
			book.count = book.get("count",0) + 1
			earned = book.count == 3
		"green": earned = book.get("rested",false)
		"indigo":
			var red: bool = move.card.suit in ["♥","♦"]
			if state.house.get("short_deck",false):
				earned = book.has("red") and book.red != red
			else:
				earned = previous > 0 and (previous > 10) != (move.card.rank > 10)
			book.red = red
		"blue":
			earned = ctx.own_build
			if not state.house.get("builds",true):
				earned = move.items.size() >= 2 and move.items.any(func(item): return item.rank != move.card.rank)
		_:
			var points := bonus(color,book,ctx)
			earned = points > 0
			captured(track,ctx,points)
	book.last = "capture"
	book.rank = move.card.rank
	if earned: seat.pack_point = 1
	return earned
