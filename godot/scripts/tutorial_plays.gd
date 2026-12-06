extends RefCounted

const Game = preload("res://scripts/campaign.gd")
const Rules = preload("res://scripts/rules.gd")
const AI = preload("res://scripts/opponent.gd")
const LESSONS = [
	["Hold Big Cassino", "The rival just trailed the 6. Take the jack now, then try for a bigger capture with Big Cassino before the deal ends.",
		["♥11", "♣10"], ["♦10", "♣11", "♠6"], ["♥4"],
		"The trail is a clue, not proof. A rival can pass up a capture. Waiting paid off here because the 4 gave your ten another group.",
		"You can take 10♦ straight away. Try taking the jack first so the ten can collect an extra group later.", 2],
	["Protect Little Cassino", "A rival can steal a build of ten. Commit ordinary cards first, then try to secure Little Cassino (2♠).",
		["♠2", "♥3", "♣10"], ["♥7", "♣8", "♦5"], ["♦10", "♠13"],
		"The rival spent a ten on the first build. That gave you time to build with 2♠. Another ten could still have spoiled it.",
		"Try building ten with 3 + 7 before you risk 2♠. The rival may spend a ten taking the cheaper build.", 3],
	["Trail to Build", "Keep Big Cassino (10♦) in hand. Find a way to build ten using your two and both fours.",
		["♦4", "♣2", "♦10"], ["♥4", "♠12"], ["♣11", "♠13"],
		"Trailing prepared 4 + 4 + 2. This worked because the rival left both fours on the table.",
		"Leave your four loose first. On your next turn the two can join both fours, provided the rival has left them.", 3],
	["One Move, Three Groups", "Play the two and announce one build of sevens that includes all four table cards.",
		["♠2", "♥7"], ["♣5", "♦3", "♠4", "♣7"], ["♠13"],
		"Your multiple build contains three separate sevens. The held seven can take them all.",
		"Select all four table cards with your two. The groups are 2 + 5, 3 + 4, and the loose seven.", 2],
]

var game := Game.new()
var lesson: Array
var index: int
var turns := 0
var done := false
var won := false
var feedback := ""

func _init(which: int) -> void:
	index = which
	lesson = LESSONS[which]
	game.open_classic(1, false, true, {}, false, 21, "", true)
	game.state.deck = []
	game.state.table = lesson[3].map(card)
	game.state.players[0].hand = lesson[2].map(card)
	game.state.players[1].hand = lesson[4].map(card)
	game.state.last = "Rival · 6♠ trailed" if which == 0 else ""

static func card(id: String) -> Dictionary:
	return {"id": id, "rank": int(id.substr(1)), "suit": id.left(1)}

func instruction() -> String:
	if done:
		return feedback
	if turns == 0:
		return lesson[1]
	match index:
		0: return "The rival left a 4. Use your ten to take Big Cassino and the separate group of 6 + 4."
		1:
			if turns == 1:
				return "The rival spent a ten. Build another ten with 2♠ and the loose 8."
			return "Take the build with the ten you kept in hand."
		2:
			if turns == 1:
				return "The fours survived. Play the two on both fours, keeping 10♦ for the capture."
			return "Take the build with 10♦."
	return lesson[1]

func play(move: Dictionary) -> void:
	if done:
		return
	turns += 1
	match index:
		0:
			won = move.type == "capture" and turns == 2 and move.items.size() == 3
		1:
			won = move.type == "capture" and move.items.any(func(item):
				return item.has("cards") and item.cards.any(func(part): return part.id == "♠2"))
		2:
			won = move.type == "capture" and CassinoRules.scoring_id(move.card) == "♦10" and move.items.any(func(item):
				return item.has("cards") and item.cards.size() == 3 and item.cards.count(card("♦4")) == 1)
		3:
			won = move.type == "build" and move.build.multiple and move.build.rank == 7 and move.build.cards.size() == 5
	game.take_turn(move)
	done = won or turns >= lesson[7] or not game.state.result.is_empty()
	if not done:
		var reply := AI.choose(game.state.table, game.player())
		if not reply.is_empty():
			game.take_turn(reply)
		done = not game.state.result.is_empty() or game.state.turn != 0
	if index == 0 and turns == 1 and move.items.any(func(item): return item.id == "♦10"):
		done = true
	if index == 1 and game.state.players[1].pile.any(func(item): return item.id == "♠2"):
		done = true
	if done:
		feedback = lesson[5] if won else lesson[6]
