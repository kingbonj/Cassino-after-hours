extends RefCounted

const Rules = preload("res://scripts/rules.gd")

static func begin(seats: int) -> Dictionary:
	var order := range(seats)
	order.shuffle()
	return {"cards":Rules.shuffled_deck(),"order":order,"draws":[],"cursor":0,"round":1,"winner":-1,"ties":[]}

static func active(draw: Dictionary) -> int:
	return -1 if draw.winner >= 0 or not draw.ties.is_empty() else int(draw.order[draw.cursor])

static func rank(card: Dictionary) -> int:
	if card.id == "♦10": return 15
	return 14 if card.rank == 1 else int(card.rank)

static func pick(draw: Dictionary, index: int) -> bool:
	var seat := active(draw)
	var card: Dictionary = draw.cards[index] if index in range(draw.cards.size()) else {}
	if seat < 0 or card.is_empty(): return false
	draw.cards[index] = {}
	draw.draws.append({"seat":seat,"card":card,"index":index})
	draw.cursor += 1
	if rank(card) == 15:
		draw.winner = seat
	elif draw.cursor >= draw.order.size():
		var best := 0
		var tied := []
		for choice in draw.draws:
			var value := rank(choice.card)
			if value > best:
				best = value
				tied = [choice.seat]
			elif value == best:
				tied.append(choice.seat)
		if tied.size() == 1: draw.winner = tied[0]
		else: draw.ties = tied
	return true

static func blind_pick(draw: Dictionary) -> bool:
	var remaining := []
	for index in draw.cards.size():
		if not draw.cards[index].is_empty(): remaining.append(index)
	return not remaining.is_empty() and pick(draw, int(remaining.pick_random()))

static func redraw(draw: Dictionary) -> void:
	if draw.ties.is_empty(): return
	draw.order = draw.ties
	draw.order.shuffle()
	draw.ties = []
	draw.draws = []
	draw.cursor = 0
	draw.round += 1
