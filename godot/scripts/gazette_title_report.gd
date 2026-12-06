extends RefCounted

const Rules = preload("res://scripts/rules.gd")
const ScoreSlip = preload("res://scripts/score_slip.gd")
const Speech = preload("res://scripts/spoken_text.gd")

# The editor gives the early results a few lines. The Lantern Club campaign
# starts a sports column, and the Palace fixtures become a regular assignment.
const DESK := {
	"cellar":["%s takes the Cellar cup","The Cellar keeps its own results on a board by the steps. The sports desk has room for the signed count."],
	"boiler":["%s comes through at the Boiler Room","We had asked for the count before the change of watch. The works scorer sent it on the same slip as the shift results."],
	"billiards":["Green Rail cup goes to %s","The Green Rail generally sends us a billiard score first. The card table gets its own line in the results to-day."],
	"lock-in":["%s has the count at the Blind Door","We file the Blind Door title beside the other local results. The house still keeps its own scorebook behind the bar."],
	"speakeasy":["%s makes a name at the Paper Lantern","The name from the small-room results is now worth setting in full. We shall follow the Lantern Club card fixtures as closely as its billiards."],
	"jazz":["%s takes the Blue Note title","We have been asked to print a little more of the play by readers who have followed the challenger since the Cellar. Here is the scorer’s account."],
	"asylum":["%s brings home the gallery cup","Two proprietors were on the card. The signed slip settles which one sat opposite the challenger. We have had enough enquiries to print the count here in full."],
	"carriage":["Night Mail title travels home with %s","The railway results used to come in a bundle. The Night Mail card count now warrants a wire of its own."],
	"salon":["Velvet Salon honours go to %s","The small-room challenger has become a regular subject in our sporting post. Readers who have asked how the captures were divided will find the hands set out below."],
	"casino":["%s claims the Palace floor","We have put a reporter at the Palace table for the whole deal. Readers who first followed this player in the small rooms can now compare their count with the proprietor’s."],
	"penthouse":["%s carries the Observatory count","The Observatory score has kept our late forme open. Readers who once wrote for the final figure alone now want the hands as well."],
	"vault":["Counting Room title signed to %s","The sports desk has set aside room on the championship page. The challenger who used to reach us on a cellar slip has earned that much attention."],
	"scarlet_ring":["%s takes the Scarlet Corner Cup","The bell went at the end of the fifth bout and half the crowd stayed standing for the cards. There were men leaning over the upper rail who used to ask us where the Copper Cellar was. To-night they knew the challenger by sight."],
	"host":["%s wins the Cloverleaf Championship","Several readers have sent us cuttings from the first room. We have put one beside the final score on the sports desk."],
}

static func note_hand(state: Dictionary) -> void:
	var hands: Array = state.get_or_add("press_hands",[])
	var previous: Array = [] if hands.is_empty() else hands.back().running
	var running := []
	var delta := []
	for seat: Dictionary in ScoreSlip.secured_count(state):
		var points: int = seat.points-seat.score_parts.cards-seat.score_parts.spades
		var totals := {"points":points,"cards":seat.pile.size()}
		var prior: Dictionary = previous[seat.seat] if not previous.is_empty() else {"points":0,"cards":0}
		running.append(totals)
		delta.append({"points":points-int(prior.points),"cards":int(totals.cards)-int(prior.cards)})
	hands.append({"seats":delta,"running":running})

static func points(count: int) -> String:
	return "%d %s" % [count,"point" if count == 1 else "points"]

static func cards(count: int) -> String:
	return "%d %s" % [count,"card" if count == 1 else "cards"]

static func name_pair(game) -> Array:
	return [str(game.state.players[0].name),Speech.display_name(game.state.players[1].name)]

static func shape(names: Array, tally: Array, hands: Array) -> String:
	var margin: int = tally[0]-tally[1]
	var copy := "%s finished with %s to spare." % [names[0],points(margin)]
	if margin == 1: copy = "A single point separated the two players at the count."
	elif margin == 2: copy = "It was close work, with only two points between them."
	elif margin >= 6: copy = "%s had a commanding margin of %s when the score was signed." % [names[0],points(margin)]
	if hands.size() < 2: return copy
	var first: Array = hands.front().running
	var last: Array = hands.back().running
	var opening: int = first[0].points-first[1].points
	var closing: int = last[0].points-last[1].points
	if opening*closing < 0:
		copy += " %s had the better of the opening hand. By the last capture, %s had the lead in points won in play." % [names[0 if opening > 0 else 1],names[0 if closing > 0 else 1]]
	elif closing == 0:
		copy += " They were still level on points won in play. The majority awards settled the count."
	elif closing < 0:
		copy += " %s led in points won in play. The final majority awards put %s ahead." % [names[1],names[0]]
	else:
		var first_hand: Array = hands.front().seats
		if first_hand[0].points+first_hand[1].points == 0:
			copy += " The opening hand passed without a scoring capture."
		elif opening == 0:
			copy += " The first hand ended level at %d apiece." % first_hand[0].points
		else:
			var seat := 0 if opening > 0 else 1
			copy += " %s was quicker off the mark, with %s in the opening hand." % [names[seat],points(first_hand[seat].points)]
		var last_hand: Array = hands.back().seats
		if last_hand[0].points+last_hand[1].points > 0:
			copy += " The final hand added %d to %s’s count and %d to %s’s before the majority awards." % [last_hand[0].points,names[0],last_hand[1].points,names[1]]
	return copy

static func plays(state: Dictionary, names: Array) -> Array:
	var cards_by_seat: Dictionary = state.get("score_slips",{})
	var lines := []
	for seat in names.size():
		var slip: Dictionary = cards_by_seat.get(str(seat),{})
		if slip.is_empty(): continue
		var count := Rules.cards_in(slip.taken).size()
		var stolen: bool = slip.taken.any(func(item): return item.has("cards") and item.get("owner",seat) != seat)
		var sweep: bool = "Sweep +1" in slip.stamps
		if not stolen and not sweep and count < 4 and int(slip.weight) < 200: continue
		var who: String = names[seat]
		var played := Rules.special_name(slip.card)
		if played.is_empty(): played = "the "+Rules.card_name(slip.card).to_lower()
		var lead := "%s took %s off the cloth with %s." % [who,cards(count),played]
		if stolen:
			lead = "%s took the other player’s build with %s, clearing %s from the cloth in that capture." % [who,played,cards(count)]
		elif sweep:
			lead = "%s played %s, took %s and swept the cloth bare." % [who,played,cards(count)]
		var stamps: Array = slip.stamps.filter(func(mark): return not mark.begins_with("Sweep"))
		if not stamps.is_empty(): lead += " The slip records %s." % ", ".join(stamps)
		lines.append(lead)
	return lines

static func hand_columns(names: Array, hands: Array) -> Array:
	if hands.is_empty(): return []
	var best := 0
	var best_hands := []
	var lines := []
	for index in hands.size():
		var scoring: Array = hands[index].seats
		for seat in scoring.size():
			var scored: int = scoring[seat].points
			if scored > best:
				best_hands.clear()
				best = scored
			if best > 0 and scored == best:
				best_hands.append("%s in hand %d" % [names[seat],index+1])
		lines.append("Hand %d · %s took %s for %s. %s took %s for %s." % [
			index+1,names[0],cards(scoring[0].cards),points(scoring[0].points),
			names[1],cards(scoring[1].cards),points(scoring[1].points)])
	var best_copy := "%s secured %s in a single hand." % [", ".join(best_hands),points(best)] if best > 0 else "Neither player secured any points in a hand before the final count."
	var columns := ["Highest-scoring hand · "+best_copy,"Order of play · One deal in %d hands. Most cards and most spades are awarded in the final count below." % hands.size()]
	columns.append_array(lines)
	return columns

static func score_columns(names: Array, rows: Array) -> Array:
	var columns := []
	for row: Dictionary in rows:
		var parts: Dictionary = row.parts
		var extra: int = row.points-int(parts.specials)-int(parts.cards)-int(parts.spades)-int(parts.sweeps)
		var copy := "Cassinos and aces %d, most cards %d, most spades %d, sweeps %d." % [parts.specials,parts.cards,parts.spades,parts.sweeps]
		if extra: copy += " Table bonuses %d." % extra
		columns.append("%s, %s · %s" % [names[row.seat],points(row.points),copy])
	return columns

static func file(game, site: String) -> Dictionary:
	var state: Dictionary = game.state
	var fixture: Dictionary = state.ladder_fixture
	var names := name_pair(game)
	var venue: String = game.venue().name
	if venue.begins_with("The "): venue = "the "+venue.trim_prefix("The ")
	var desk: Array = DESK.get(site,["%s wins the title",""])
	var tally := [0,0]
	for row: Dictionary in state.standings: tally[row.seat] = row.points
	var hands: Array = state.get("press_hands",[])
	var article := [shape(names,tally,hands)]
	var highlights := plays(state,names)
	for index in highlights.size():
		article.append(("From the scorer’s slip · " if index == 0 else "")+highlights[index])
	var earlier: int = game.Ladder.book(game).results.filter(func(row): return row.get("fixture","") == fixture.id).size()
	if earlier > 0:
		article.append("This was %s’s first successful count in %d attempts at this title." % [names[0],earlier+1])
	if not str(desk[1]).is_empty(): article.append(desk[1])
	var summary := "%s took the title at %s from %s by %d to %d." % [names[0],venue,names[1],tally[0],tally[1]]
	return {"headline":desk[0] % names[0],"text":summary,"night":game.apartment().night,
		"scorecard":"%s %d   •   %s %d" % [names[0],tally[0],names[1],tally[1]],
		"match_report":{"site":site,"lead":int(fixture.level) > 4,"story":article,
			"score":score_columns(names,state.standings),"hands":hand_columns(names,hands)}}
