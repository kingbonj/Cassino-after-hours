class_name DealItems
extends RefCounted

const SIGNATURES = {
	"standard": {"slot": "♦6", "name": "Printer’s Tally Clip", "kind": "capture",
		"art_path": "res://assets/art/scarlet_ring/tally_clip.png",
		"text": "+48 base on your next capture of one loose matching rank."},
	"red": {"slot": "♥1", "name": "Double Pour Voucher", "kind": "voucher",
		"text": "Up to 10 credits off each of your first two orders. Voucher orders can be placed even with a glass on the table."},
	"orange": {"slot": "♦8", "name": "Freight Receipt", "kind": "capture",
		"text": "+75 base on your next capture that takes at least three table cards."},
	"yellow": {"slot": "♥7", "name": "Last Call Bell", "kind": "capture",
		"text": "×2 on your next sweep."},
	"green": {"slot": "♣5", "name": "Express Drinks Chit", "kind": "voucher",
		"text": "Up to 10 credits off each of your first two orders, bypassing the glass limit. Voucher orders arrive one round sooner, with a one-round minimum."},
	"blue": {"slot": "♦9", "name": "Drafting Kit", "kind": "build",
		"text": "Your next build banks +55 base for your next capture."},
	"indigo": {"slot": "♠12", "name": "Court Pass", "kind": "capture",
		"text": "×1.75 on your next capture that alternates between a face card and a numeral."},
	"violet": {"slot": "♣2", "name": "Small Change Purse", "kind": "capture",
		"text": "Add 6 credits to the victory purse and +45 base once when your next capture includes an ace or a two."},
	"black": {"slot": "♠8", "name": "House Insurance", "kind": "guard",
		"text": "In a duel against a boss, absorb the next 30 boss pressure. At another table, earn +80 base once for taking Big or Little Cassino."},
	"white": {"slot": "♥10", "name": "Tasting Voucher", "kind": "voucher",
		"text": "Up to 10 credits off your first two wine orders through the glass limit. Voucher wines last one extra round."},
	"secret": {"slot": "♣11", "name": "Trapdoor Key", "kind": "capture",
		"text": "×1.75 on your next capture immediately after building or when you collect your own build."},
}

static func new_deal() -> Dictionary:
	return {"claimed": false, "used": false, "armed": false, "orders": 0, "guard": 0, "notice": ""}

static func covers(color: String, drink: Dictionary) -> bool:
	return color != "white" or drink.group == "Wine"

static func capture_bonus(color: String, context: Dictionary) -> Dictionary:
	match color:
		"standard":
			if context.get("straight_match",false): return {"base":48}
		"orange":
			if context.cards.size() >= 4: return {"base": 75}
		"yellow":
			if context.sweep: return {"factor": 2.0}
		"indigo":
			if context.relay: return {"factor": 1.75}
		"violet":
			if context.cards.any(func(card): return card.rank <= 2): return {"base": 45,"credits": 6}
		"black":
			if context.cassino: return {"base": 80}
		"secret":
			if context.previous_move == "build" or context.get("own_build",false): return {"factor": 1.75}
	return {}
