extends RefCounted

const GUIDE = [
	["Choose what you take", "Most cards is worth 3 points, most spades 1. Big Cassino (10♦) is worth 2. Little Cassino (2♠) and each ace are worth 1. Compare a large haul with a smaller capture that takes a scoring card."],
	["Look for extra groups", "Before playing an 8, check for loose 8s and separate sums of 8. With 8, 5, 3, 6 and 2 on the table, one 8 can take all five. Each card belongs to just one group."],
	["Build with a way back", "Keep a matching card and count the other copies you have seen. Rivals can take any build of a rank they hold. They can also raise a single build. A multiple build fixes its rank, and any matching loose cards or sums can go with it when captured."],
	["Watch what you leave", "A lone card invites a sweep if the next player can match it. Check whether sweep points are enabled. Before trailing or making a partial capture, check which ranks you leave available. Track seen aces, scoring cards and the ranks you expect to play."],
	["Plan the last capture", "Once the stock is empty, check who plays last. The last capture takes any residue. As dealer, consider saving a court card when a matching court is likely to survive. An earlier final capture can still win the residue."],
	["Play with a partner", "With opposite-seat partners, count both piles as a team. If your partner trails a card, consider whether they can take it next time around before you change the layout. You still need your own matching card for any build you make."],
]

static func advice(state: Dictionary, move := {}) -> String:
	if state.deck.is_empty():
		if state.dealer == 0:
			return "You play last this deal. Keep a capture in reserve if you can. Taking last also earns the leftover cards."
		return "The stock is empty. Aim for the last capture before the dealer can take it. The leftover cards go with it."
	if move.get("type") == "build":
		if move.build.multiple:
			return "That multiple build fixes the rank. A rival can still take it with a match, so plan when to cash it in."
		return "A rival can raise or take that single build. Count the matching ranks you’ve seen before trusting it to come back."
	var cards := CassinoRules.cards_in(move.get("items", state.table))
	if cards.any(func(card): return CassinoRules.special(card) > 0) or (not move.is_empty() and CassinoRules.special(move.card) > 0):
		return "Weigh the scoring cards against the size of the haul. Big Cassino is worth two points. Little Cassino and each ace are worth one."
	if move.get("type") == "capture" and move.items.size() > 1:
		return "Look for another matching rank or separate sum before you commit. One number card can take several groups."
	if move.get("type") == "trail" or state.table.size() <= 1:
		return "Think about what the next player can take. Leaving one loose card gives them an easy clear if they can match it."
	if state.table.any(func(item): return item.has("cards")):
		return "A matching rank can take a build and any separate matching groups. A multiple build still belongs to whoever captures it."
	return "Keep track of the ranks you’ve seen. When two captures look alike, extra spades can swing the spade point and extra cards can swing three."
