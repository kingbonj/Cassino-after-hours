extends RefCounted

const CHANCE := 0.21
const WINDOWS := [3, 7, 11]
const KINDS := {
	"chat": [["listen", "Hear them out"], ["decline", "Keep playing"]],
	"market": [["buy", "Buy a permanent card change"], ["decline", "Pass"]],
	"buyer": [["sell", "Sell a retired card · +8 credits"], ["pawn", "Sell one piece of junk · +3 credits"], ["barter", "Trade a retired card for another"], ["decline", "Keep your things"]],
	"meeting": [["agree", "Agree to meet away from the table"], ["decline", "Leave it alone"]],
	"message": [["agree", "Offer to pass on the message"], ["decline", "Stay out of it"]],
	"promise": [["agree", "Promise to refuse the offer"], ["decline", "Return the parcel"]],
	"theft": [["challenge", "Ask the floor staff to intervene"], ["decline", "Let the credits go"]],
	"con": [["risk", "Take their word for it · 6 credits"], ["inspect", "Check it and walk away"]],
	"flirt": [["listen", "Share a conversation"], ["decline", "Politely decline"]],
	"threat": [["report", "Ask the venue to handle it"], ["pay", "Pay to end the argument · 5 credits"]],
	"brawl": [["report", "Step back and call the floor staff"], ["stand", "Stand your ground"]],
	"follow_meeting": [["complete", "Hear the secret"], ["decline", "Call off the meeting"]],
	"follow_message": [["complete", "Pass on the message"], ["decline", "Keep it to yourself"]],
	"follow_promise": [["refuse", "Keep your promise and refuse"], ["betray", "Sell the parcel · +15 credits"]],
}
const TARGETS := {
	"check_the_hinge": "juno", "to_the_dealer": "gideon", "quiet_address": "iris",
	"cutting_room": "hollis", "sealed_letter": "osric", "borrowed_tune": "odette",
}
const SECRETS := {
	"after_the_last_train": "The harbour log contains two entries for one crossing. Silas kept the copy signed by the crew.",
	"the_fourth_chair": "One of the old order's members never left town. Elspeth has been feeding her, and wants her name kept out of the register.",
	"a_folded_ledger": "The initials on the missing wages page belong to three floor workers. Lev kept their receipts where the owners couldn't find them.",
	"last_spoon": "The station cook before Moss ran a meals tab for travellers who couldn't pay. The names on the note are the neighbours who paid it off.",
}

var catalog: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/table_encounters.json"))
var random := RandomNumberGenerator.new()

func _init() -> void:
	random.randomize()

static func account(collection: Dictionary) -> Dictionary:
	return collection.get_or_add("table_encounters", {"tables": {}, "leads": [], "satchel": [], "notes": []})

func description(id: String) -> Dictionary:
	for event in catalog:
		if event.id == id: return event
	return {}

func choose(venue: String, excluded: Array, last: String, seen := []) -> Dictionary:
	var pool := catalog.filter(func(event): return venue in event.venues and not (venue == "boiler" and event.id == "river_pass") and event.actor not in excluded and event.kind != last)
	if pool.is_empty():
		return {}
	var fresh := pool.filter(func(event): return event.id not in seen)
	if not fresh.is_empty():
		pool = fresh
	var card: Dictionary = pool[random.randi_range(0, pool.size() - 1)].duplicate()
	card.roll = random.randi_range(0, 99)
	return card
