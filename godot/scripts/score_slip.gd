extends RefCounted

const Rules = preload("res://scripts/rules.gd")

# Count only points already secured. Until an absolute majority is reached the
# end-of-deal awards for most cards and most spades can still change hands.
static func secured(state: Dictionary, actor: int) -> Dictionary:
	var snapshot := secured_count(state)
	var nearest := 0
	for rival in snapshot:
		if rival.seat != actor: nearest = maxi(nearest,rival.points)
	return {"margin":snapshot[actor].points-nearest, "parts":snapshot[actor].score_parts}

static func secured_count(state: Dictionary) -> Array:
	var snapshot := []
	for seat in state.players:
		snapshot.append({"seat":seat.seat, "pile":seat.pile, "sweeps":seat.sweeps,
			"fed_point":seat.get("fed_point",0), "charter_points":seat.get("charter_points",0), "tide_points":seat.get("tide_points",0)})
	Rules.score_deal(snapshot,state.sweep_scoring,state.get("house",{}),true)
	return snapshot

# Keep one representative capture per seat and the most recent lead change. A tally can be reopened after a reload without
# retaining a move log or revealing anything that was in an opponent's hand.
static func capture(state: Dictionary, player: Dictionary, move: Dictionary, before: Array, sweep: bool, previous: Dictionary) -> void:
	var stamps := PackedStringArray()
	var points := 0
	for card in [move.card] + Rules.cards_in(move.items):
		var value := Rules.special(card)
		if value:
			var title := Rules.special_name(card)
			stamps.append("%s +%d" % [title if title else Rules.label(card), value])
			points += value
	if sweep:
		stamps.append("Sweep +1")
		points += 1
	var current := secured(state,player.seat)
	for category: String in ["cards","spades","charter","tide_egg"]:
		var gain := int(current.parts.get(category,0)) - int(previous.parts.get(category,0))
		if gain > 0:
			var caption: String = {"cards":"Most cards secured","spades":"Most spades secured","charter":"Daybreak","tide_egg":"Turning Tide"}[category]
			stamps.append("%s +%d" % [caption,gain])
			points += gain
	var slips: Dictionary = state.get_or_add("score_slips", {})
	var key := str(player.seat)
	var weight := 100 * points + Rules.cards_in(move.items).size()
	var new_margin: int = current.margin
	var lead: bool = previous.margin <= 0 and new_margin > 0
	if new_margin >= 0 and state.get("lead_capture",{}).get("seat",player.seat) != player.seat:
		state.erase("lead_capture")
	if not lead and weight < slips.get(key, {}).get("weight", 0): return
	var example := {"before":before, "actor":player.name, "card":move.card, "taken":move.items, "left":move.remaining,
		"stamps":Array(stamps), "weight":weight}
	if lead:
		example.lead = new_margin
		example.seat = player.seat
		state.lead_capture = example
	if weight >= slips.get(key,{}).get("weight",0): slips[key] = example

static func featured(state: Dictionary) -> Dictionary:
	var standings: Array = state.get("standings", [])
	if standings.is_empty(): return {}
	var lead: Dictionary = state.get("lead_capture",{})
	if lead.get("seat",-1)==standings[0].seat and (standings.size()==1 or standings[1].place!=1): return lead
	var slips: Dictionary = state.get("score_slips", {})
	for row in standings:
		if slips.has(str(row.seat)): return slips[str(row.seat)]
	return {}

static func account(slip: Dictionary) -> String:
	var names := PackedStringArray()
	for item in slip.taken:
		var name := Rules.spoken_label(item)
		if item.has("cards"): name += " ("+", ".join(item.cards.map(Rules.label))+")"
		names.append(name)
	return "%s played %s and took %s." % [slip.actor, Rules.label(slip.card), ", ".join(names)]

static func keepsake(game, witness: String, prior_losses: int) -> void:
	var state: Dictionary = game.state
	var rows: Array = state.standings
	var slip := featured(state)
	if rows.size() != 2 or slip.is_empty(): return
	var home: Dictionary = game.apartment()
	var id := "marked_title_card" if witness else "sports_desk_cutting"
	if home.mail.has(id): return
	var margin: int = rows[0].points - rows[1].points
	if witness == "" and not (prior_losses >= 3 or margin == 1 or (prior_losses == 0 and margin >= 4)): return
	var heading: String = "%s, %d–%d over %s." % [game.venue().name, rows[0].points, rows[1].points, rows[1].name]
	var line := account(slip)
	if witness == "":
		if prior_losses >= 3: heading += " The scorer underlined the %d earlier entries marked ‘retry’ against this opponent here." % prior_losses
		elif prior_losses == 0 and margin >= 4: heading += " The sports desk circled the winning margin of %d." % margin
		home.mail[id] = ["A cutting from the sports desk",heading+" The printer has boxed one capture in heavy ink. "+line+" There’s a second copy rolled into the wrapper for you to keep."]
	else:
		var closing := "I kept my little pencil tucked behind my ear through supper so I could get the suits right. Thought you ought to have it."
		match witness:
			"Hettie Pike": closing = "Elsie will ask me to lay that out with the laundry buttons. I saved you the original."
			"Dev Malik": closing = "I punched the score in a spare fare. Hold it up to the kitchen lamp. Every hole's yours."
			"Nell": closing = "I was halfway through my tea. Still had the cup at my mouth when they chalked up the score."
		home.mail[id] = [witness+" · A marked scorecard",heading+" In pencil on the back: "+line+" "+closing+" — "+witness]
