extends RefCounted

const Rules = preload("res://scripts/rules.gd")
const Puzzle = preload("res://scripts/score_puzzle.gd")
const SCORERS := ["Mae", "Nell", "Leo", "Kit"]
# The scorer supplies two candidates, a few loose cards, and the next player’s known reply.
const LAYOUTS := [
	[["♦10","♠2","♣3"],["♥10","♥5"],"♠5"],
	[["♥1","♣6","♠7"],["♦7","♠1"],"♥7"],
	[["♠2","♦2","♣4"],["♥2","♠4"],"♦4"],
	[["♠13","♦10","♣1"],["♥13","♦1"],"♣10"],
	[["♥1","♠2","♦3"],["♣3","♦1"],"♥3"],
	[["♦10","♣4","♥6"],["♠10","♥4"],"♣10"],
	[["♣11","♠1","♦5"],["♥11","♥6"],"♦6"],
	[["♦1","♣1","♥8"],["♠1","♦8"],"♣8"]
]

static func week(night: int) -> int:
	return 1 + floori((maxi(1,night)-1)/7.0)

static func marks(move: Dictionary) -> int:
	if move.type != "capture": return 0
	var total := int(move.remaining.is_empty())
	for card in [move.card]+Rules.cards_in(move.items): total += Rules.special(card)
	return total

static func describe(move: Dictionary) -> String:
	if move.type == "trail": return "Trail " + Rules.label(move.card)
	return "%s takes %s" % [Rules.label(move.card), " + ".join(move.items.map(Rules.label))]

static func replies(board: Array, hand: Array, seat: int) -> Array:
	var result := []
	for card in hand:
		for mask in range(1 << board.size()):
			var picked := []
			for i in board.size():
				if mask & (1 << i): picked.append(board[i])
			for move in Rules.moves(board,{"seat":seat,"hand":hand},card,picked):
				if move.type in ["capture","trail"]: result.append(move)
	return result

# A printed two-play problem. All information, including the reply card, is public.
static func column(number: int) -> Dictionary:
	var layout: Array = LAYOUTS[(number-1)%LAYOUTS.size()]
	var rotate := posmod(floori((number-1)/float(LAYOUTS.size())),4)
	var face := func(id: String) -> Dictionary:
		var suit: String = Rules.SUITS[(Rules.SUITS.find(id.left(1))+rotate)%4]
		return Puzzle.card(suit+id.substr(1))
	var board: Array = layout[0].map(face)
	var hand: Array = layout[1].map(face)
	var reply: Dictionary = face.call(layout[2])
	var lines := []
	for move in replies(board,hand,0):
		var options := replies(Rules.table_after(move),[reply],1)
		var answer: Dictionary = options[0]
		for candidate in options:
			if marks(candidate) > marks(answer) or (marks(candidate)==marks(answer) and candidate.items.size()>answer.items.size()):
				answer=candidate
		lines.append({"label":describe(move), "answer":describe(answer), "won":marks(move), "given":marks(answer),
			"net":marks(move)-marks(answer), "sweep":answer.type=="capture" and answer.remaining.is_empty()})
	var captures := []
	for i in lines.size():
		if "takes" in lines[i].label: captures.append(i)
	var local_index: int = captures[(number-1)%captures.size()]
	return {"board":board,"hand":hand,"reply":reply,"lines":lines,"local":SCORERS[(number-1)%SCORERS.size()],"pick":local_index}

static func file(game, number: int, index: int) -> bool:
	var home: Dictionary = game.apartment()
	if number < 1 or number > week(home.night): return false
	var results: Dictionary = home.get_or_add("gazette_deals",{})
	var key := str(number)
	if results.has(key): return false
	var issue := column(number)
	if index < 0 or index >= issue.lines.size(): return false
	results[key] = {"choice":index,"night":home.night}
	if game.save()==OK: return true
	results.erase(key)
	return false

static func broadcast(game) -> String:
	var home: Dictionary = game.apartment()
	var records: Dictionary = home.get("gazette_deals",{})
	for key in records:
		if int(records[key].night)+1 != int(home.night): continue
		var issue := column(int(key))
		var local: Dictionary = issue.lines[issue.pick]
		var alt: Dictionary = issue.lines.filter(func(line): return "takes" in line.label and line.label != local.label)[0]
		return "Gazette table, week %s. %s: “%s. I make it %d for me, %d against.” At the rail: “I'd play the other capture. %s. Count it again!”" % [key,issue.local,local.label,local.won,local.given,alt.label]
	if posmod(int(home.night)-1,7) == 1:
		return "Letters already coming in about this week’s Gazette deal. One reader has sent shirt buttons for the cards and a diagram of which way up to put them."
	return ""
