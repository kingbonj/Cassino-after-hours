extends RefCounted

static var closed_art: ShaderMaterial = make_closed_art()

static func make_closed_art() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/closed_address.gdshader")
	return material

const DAYS := ["Monday","Tuesday","Wednesday","Thursday","Friday","Saturday","Sunday"]
# Monday is market night. The dock trades and the uptown houses take different nights off.
const HOURS := {
	"cellar":[0,1,2,3,4,5], "boiler":[0,1,3,4,6], "billiards":[0,2,4,5,6],
	"lock-in":[0,2,3,5,6], "speakeasy":[0,1,3,4,5], "jazz":[0,2,3,4,5],
	"carriage":[0,1,2,4,6], "salon":[0,2,4,5], "casino":[0,1,3,4,5,6],
	"penthouse":[0,2,4,6], "vault":[0,1,2,3,4], "host":[0,3,5,6],
	"office":[0,1,2,3,4], "net_loft":[1,3,4,5,6], "pier":[0,1,2,3,4,5,6]
}
const OFFICE := [
	"Seven ships in the old oil ledger. Only one captain renews his papers this year. The clerk uses the other six pigeonholes for harbour league scores.",
	"A carpenter invoices the town for taking the whale-oil hoist down. He has crossed out ‘scrap timber’ and written ‘schoolhouse floor’.",
	"Someone kept two lists of the Mercy Ann’s crew. One lists fourteen hands, the other thirteen. There are fourteen marks against the pay.",
	"The last barrel has been empty so long its hoops have fallen off. The night clerk has planted chives in it.",
	"A widow has pinned her ferry ticket to the old signing-on sheet. In the margin a clerk has written: Paid to her in person."
]
const NETS := {
	1:"Herring mesh hangs where the great towing warp once dried. The loft still smells of tar, but these smaller nets take a family one evening to mend.",
	3:"A sailmaker measures a boy against the old cutting bench. His grandmother’s height is scratched in it too, beside the name of a ship.",
	4:"Someone has picked a child’s blue mitten out of a coil. It hangs on the warm side of the lamp beneath the evening Cassino score.",
	5:"The menders mend their pockets last. Three cork floats and a tram ticket spill out when a coat comes off its peg.",
	6:"The Sunday crew sorts the old gear without speaking. At six the wireless gives the first capture and every head comes up."
}

static func weekday(night: int) -> int:
	return posmod(night-1,7)

static func open(site: String, night: int) -> bool:
	return weekday(night) in HOURS[site]

static func hours(site: String) -> String:
	if HOURS[site].size() == 7: return "Daily"
	var days := PackedStringArray()
	for day in HOURS[site]: days.append(DAYS[day].left(3))
	return ", ".join(days)

static func closure(site: String, night: int) -> String:
	return closed_days(HOURS[site], night)

static func closed_days(days: Variant, night: int) -> String:
	if weekday(night) in days: return ""
	for offset in range(1,8):
		if weekday(night+offset) in days: return "Closed on %s. Next opening: %s." % [DAYS[weekday(night)],DAYS[weekday(night+offset)]]
	return ""

static func wharf_record(game) -> Dictionary:
	return game.apartment().get_or_add("old_quay",{})

const QUAY_ADDRESSES := {"office":"Tide Office","net_loft":"Net Loft","pier":"Sunset Pier"}

static func knows_quay_address(game, site: String) -> bool:
	var home: Dictionary = game.apartment()
	var record: Dictionary = home.get("old_quay",{})
	if record.get("addresses",false) or record.has("ledger"): return true
	var journey: Dictionary = home.get("journeys",{}).get("town_harbour_"+str(QUAY_ADDRESSES[site]),{})
	if int(journey.get("outbound",0)) > 0: return true
	if site == "pier":
		return not game.CellarLife.record(game,"pier").is_empty() or not home.get("pier_day",{}).is_empty() or not home.get("pier_creel",{}).is_empty() or not home.get("pier_finds",{}).is_empty()
	return false

static func examine(game,site: String) -> String:
	var night: int = game.apartment().night
	if not site in ["office","net_loft"] or not open(site,night): return ""
	var w := wharf_record(game)
	if w.get("withdrawn",false): return "The tide clerk has the Mercy Ann’s paybook back." if site == "office" else "The menders have gone back to their nets."
	if w.has("resolved"): return "The fourteenth line now reads M. Glass. A new hand has left a sprig of sea lavender between the pages." if site == "office" else "The menders have tied a fresh blue loop for M. Glass."
	if site == "office":
		if w.has("register"):
			w.resolved = true
			return "You lay the brass rubbing across the gap in the register. M. Glass, galley hand. The clerk writes the name in pencil: ‘Until her family tells me different.’ Against the final voyage somebody entered a return tide, but no arrival date."
		w.ledger = true
		return "In the Mercy Ann's paybook the fourteenth hand has an empty line. A scrap of blue net twine is sewn through the page. Someone in the net loft might recognise that knot."
	if w.has("register"): return "The mender recognises the name on your rubbing. Take it to the tide clerk while the office is open."
	if w.has("ledger"):
		w.knot = true
		return "The tag on that blue splice reads ‘galley’. The menders say the galley bench went to the pier when the fleet broke up. Feel under the seat nearest the old slip."
	return "Fourteen blue loops hang beneath a board marked MERCY ANN. The tide office kept the paybook when the owners left town."
