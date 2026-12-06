extends RefCounted

const Rules = preload("res://scripts/rules.gd")
const KNOWLEDGE := {
	"carbon":"The divided carbon · Quinn lays the two account slips apart. As one dries the other grows wet. Each bears a different street address.",
	"chair":"The witness’s impression · The Host seats you beside the ledger. The ninth chair leaves a signature in the carbon; the scorer’s stool leaves only the pressure of the pen."
}
static var catalogue: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/score_puzzles.json"))
var spec: Dictionary
var hand: Array
var table: Array
var turns := 0
var points := 0
var replies: Array
var last_play: Dictionary
var last_reply: Dictionary
var last_reply_text := ""
var opponent_points := 0
var prize_taken_by := -1

func _init(entry: Dictionary) -> void:
	spec = entry
	hand = spec.hand.map(card)
	replies = spec.get("replies", []).map(card)
	table = []
	for slot in spec.table:
		if slot is String:
			table.append(card(slot))
		else:
			var parts: Array = slot.cards.map(card)
			var total: int = parts.reduce(func(n, part): return n + part.rank, 0)
			table.append({"id":parts[0].id, "rank":int(slot.rank), "cards":parts, "owner":int(slot.get("owner",1)), "multiple":total > slot.rank})

static func card(id: String) -> Dictionary:
	return {"id":id,"rank":int(id.substr(1)),"suit":id.left(1)}

static func options(board: Array, held: Array, played: Dictionary, selected: Array) -> Array:
	return Rules.moves(board, {"seat":0, "hand":held}, played, selected)

static func value(move: Dictionary) -> int:
	if move.type != "capture":
		return 0
	var cards := [move.card] + Rules.cards_in(move.items)
	var total := cards.size() + int(move.remaining.is_empty())
	for taken in cards:
		total += Rules.special(taken)
	for item in move.items:
		if item.get("owner", -1) == 0:
			total += 3
	return total

static func board_after(move: Dictionary) -> Array:
	return Rules.table_after(move)

static func kind(entry: Dictionary) -> String:
	return entry.get("goal","score")

static func named_card(entry: Dictionary) -> String:
	var target := card(entry.prize_card)
	var name := Rules.special_name(target)
	return Rules.label(target) if name.is_empty() else "%s (%s)" % [name,Rules.label(target)]

static func capture_cards(move: Dictionary) -> Array:
	if move.get("type","") != "capture": return []
	return [move.card] + Rules.cards_in(move.items)

static func direct_points(move: Dictionary) -> int:
	if move.type != "capture": return 0
	var score := int(move.remaining.is_empty())
	for taken in capture_cards(move): score += Rules.special(taken)
	return score

func takes_prize(move: Dictionary) -> bool:
	if not spec.has("prize_card"): return false
	return capture_cards(move).any(func(taken): return taken.id == spec.prize_card)

# Each shown reply is committed to a particular card. Inspect every legal
# capture with that card, including sums, combinations and occupied builds.
func choose_reply() -> Dictionary:
	var shown: Dictionary = replies[turns-1]
	var opponent := {"seat":1,"hand":replies.slice(turns-1)}
	var best := {}
	var best_points := -1
	var best_size := -1
	var best_has_prize := false
	for mask in range(1, 1 << table.size()):
		var group := []
		for i in table.size():
			if mask & (1 << i): group.append(table[i])
		if not Rules.capture(shown,group): continue
		var remaining := table.filter(func(item): return not group.has(item))
		if not Rules.reserves(opponent,shown,remaining): continue
		var move := {"type":"capture","card":shown,"items":group,"remaining":remaining}
		var has_prize := kind(spec) == "secure_card" and takes_prize(move)
		var score := direct_points(move)
		var count := capture_cards(move).size()
		if has_prize != best_has_prize:
			if not has_prize: continue
		elif score < best_points or (score == best_points and count <= best_size):
			continue
		best = move
		best_points = score
		best_size = count
		best_has_prize = has_prize
	if not best.is_empty(): return best
	var trail := Rules.moves(table,opponent,shown,[])
	assert(not trail.is_empty(), "Unplayable reply in " + str(spec.id))
	return trail[0]

func play_reply() -> void:
	last_reply = choose_reply()
	table = board_after(last_reply)
	if last_reply.type == "trail":
		last_reply_text = "Opponent trailed %s." % Rules.label(last_reply.card)
		return
	opponent_points += direct_points(last_reply)
	if takes_prize(last_reply): prize_taken_by = 1
	var items := PackedStringArray()
	for item in last_reply.items: items.append(Rules.label(item))
	var action := "swept" if table.is_empty() else "took"
	last_reply_text = "Opponent %s %s with %s." % [action,", ".join(items),Rules.label(last_reply.card)]

func play(played: Dictionary, selected: Array, kind: String, rank: int) -> bool:
	if finished() or not hand.has(played):
		return false
	for index in selected.size():
		if not table.has(selected[index]) or selected.find(selected[index]) != index:
			return false
	# The UI clears its selection as the play animates. Retain the capture for
	# the result screen and any objective that inspects the final take.
	for move in options(table, hand, played, selected.duplicate()):
		if move.type == kind and move.get("build", {}).get("rank", 0) == rank:
			points += value(move)
			hand.erase(played)
			table = board_after(move)
			turns += 1
			last_play = move
			if takes_prize(move): prize_taken_by = 0
			last_reply = {}
			last_reply_text = ""
			if turns <= replies.size(): play_reply()
			return true
	return false

func finished() -> bool:
	if turns >= spec.limit: return true
	match kind(spec):
		"secure_card": return prize_taken_by >= 0
		"deny_points": return opponent_points > 0
		"sweep","build_capture": return prize_taken_by >= 0
	return false

func own_builds_in_last_capture() -> int:
	if last_play.get("type","") != "capture": return 0
	return last_play.items.filter(func(item): return item.get("owner",-1) == 0).size()

func solved() -> bool:
	if kind(spec) == "secure_card": return prize_taken_by == 0
	if turns != spec.limit: return false
	if spec.has("prize_card") and not takes_prize(last_play): return false
	match kind(spec):
		"score": return points == spec.target
		"deny_points": return opponent_points == 0
		"sweep": return last_play.type == "capture" and last_play.remaining.is_empty()
		"build_capture": return own_builds_in_last_capture() >= spec.get("min_builds",1)
	return false

static func entry_for(id: String) -> Dictionary:
	for entry in catalogue:
		if entry.id == id:
			return entry
	return {}

static func objective(entry: Dictionary) -> String:
	var span := "%d %s" % [entry.limit, "turn" if entry.limit == 1 else "turns"]
	var when := "first" if entry.limit == 1 else "second" if entry.limit == 2 else "third"
	var prize := " with %s in the take" % named_card(entry) if entry.has("prize_card") else ""
	match kind(entry):
		"sweep": return "Sweep the table on your %s turn%s." % [when,prize]
		"deny_points": return "Give up no points on the opponent’s next play." if entry.limit == 1 else "Keep your opponent scoreless for %d replies." % entry.limit
		"secure_card": return "Win %s within %s. Keep it out of the opponent’s pile." % [named_card(entry),span]
		"build_capture":
			var builds := "two of your own builds together" if entry.get("min_builds",1) == 2 else "your own build"
			return "Capture %s on your %s turn%s." % [builds,when,prize]
	return "Achieve the highest possible score: %d points in %s!" % [entry.target,span]

func reply_preview() -> String:
	if finished() or turns >= replies.size(): return ""
	var shown := PackedStringArray()
	for reply in replies.slice(turns): shown.append(Rules.label(reply))
	return "Opponent plays " + ", then ".join(shown)

func status_text() -> String:
	match kind(spec):
		"deny_points": return "POINTS GIVEN UP   %d" % opponent_points
		"secure_card":
			var label := Rules.label(card(spec.prize_card))
			if prize_taken_by == 0: return "%s · IN YOUR PILE" % label
			if prize_taken_by == 1: return "%s · IN OPPONENT’S PILE" % label
			if hand.any(func(held): return held.id == spec.prize_card): return "%s · IN YOUR HAND" % label
			for item in table:
				if item.has("cards") and item.cards.any(func(part): return part.id == spec.prize_card):
					return "%s · IN %s" % [label,Rules.build_label(item).to_upper()]
				if item.id == spec.prize_card: return "%s · ON THE TABLE" % label
			return "%s · IN OPPONENT’S HAND" % label
		"sweep": return "LEFT ON THE TABLE   %d" % table.size()
		"build_capture": return "YOUR BUILDS IN PLAY   %d" % table.filter(func(item): return item.get("owner",-1) == 0).size()
	var score := "SCORE   %d / %d" % [points,spec.target]
	if spec.limit == 2: return score + "   ·   YOU PLAY BOTH TURNS"
	if spec.limit == 3: return score + "   ·   YOU PLAY ALL THREE TURNS"
	return score

func result_text() -> String:
	var goal := kind(spec)
	if goal == "score":
		return "%d points" % points if solved() else "You scored %d of %d possible points." % [points,spec.target]
	if goal == "deny_points":
		if solved(): return "Your opponent earned no points."
		var reasons := PackedStringArray()
		for taken in capture_cards(last_reply):
			if Rules.special(taken) > 0:
				var title := Rules.special_name(taken)
				reasons.append("%s +%d" % [Rules.label(taken) if title.is_empty() else title, Rules.special(taken)])
		if last_reply.remaining.is_empty(): reasons.append("sweep +1")
		return "Your opponent earned %d %s (%s)." % [opponent_points,"point" if opponent_points == 1 else "points",", ".join(reasons)]
	if goal == "secure_card":
		var target := named_card(spec)
		if solved(): return "You won %s on turn %d." % [target,turns]
		return "Your opponent won %s." % target if prize_taken_by == 1 else "%s never reached your pile." % target
	if prize_taken_by == 1: return "Your opponent took %s before you could collect it." % named_card(spec)
	if turns < spec.limit: return "You collected %s before the required turn." % named_card(spec)
	if spec.has("prize_card") and not takes_prize(last_play): return "The last capture had to include %s." % named_card(spec)
	if goal == "sweep":
		if solved(): return "You swept the table on turn %d." % turns
		return "Your last play needed to capture every card on the table."
	var count := own_builds_in_last_capture()
	if count == 0: return "Your last play needed to collect a build you owned."
	if not solved(): return "You collected one build. You needed two in the same take."
	return "You collected %s on turn %d." % ["both builds" if count == 2 else "your build",turns]

static func solved_count(game) -> int:
	var records: Dictionary = game.profile.get("score_puzzles", {})
	var count := 0
	for entry in catalogue:
		if records.get(entry.id, {}).get("solved", false):
			count += 1
	return count

static func reward_text(game, entry: Dictionary) -> String:
	var reward: Dictionary = entry.reward
	if reward.has("knowledge"):
		return KNOWLEDGE[reward.knowledge]
	if reward.has("item"):
		return game.loot.item(reward.item).name
	return "%d credits" % game.credit_reward(reward.credits)

static func festival_for(game, id: String) -> String:
	var events: Dictionary = game.Festivals.catalogue()
	for festival: String in events:
		if events[festival].ladder_puzzle == id: return festival
	return ""

static func ladder_venue(entry: Dictionary) -> String:
	# The postal hand is a three-star problem. File it with the Green Rail batch.
	return "billiards" if entry.id == "antwerp_under_seal" else entry.venue

static func ladder_offer(game, entry: Dictionary, festival := "") -> bool:
	if not game.Ladder.active(game) or game.match_save_blocked(): return false
	var featured := festival_for(game,entry.id)
	if not festival.is_empty():
		return featured == festival and game.Ladder.festival_available(game,festival)
	if not featured.is_empty():
		var closing: Dictionary = game.Ladder.festival_closing_venue(game,featured)
		return game.Ladder.book(game).titles.has(closing.get("id",""))
	var venue := ladder_venue(entry)
	var index: int = game.Ladder.sheets().find_custom(func(row): return row.venue == venue)
	var reached: int = game.Ladder.ASYLUM_AFTER if game.Ladder.asylum_due(game) else game.Ladder.book(game).level
	return index >= 0 and reached >= index+1

static func ladder_credit_prize(entry: Dictionary) -> int:
	return int(entry.reward.get("credits",16 if entry.reward.has("knowledge") else 12))

static func ladder_reward_text(game, entry: Dictionary, festival := "") -> String:
	if not festival.is_empty():
		var year: int = game.Ladder.festival_year(game,festival)
		return "Festival prize already collected" if game.Festivals.part(game,festival,year).get("midway_paid",false) else (
			game.Festivals.catalogue()[festival].souvenir[0]+" and 4 credits")
	var item: String = entry.reward.get("item","")
	if not item.is_empty() and not game.loot.item(item).is_empty() and not game.Collectibles.account(game.profile).owned.has(item):
		return game.loot.item(item).name
	return "%d credits" % ladder_credit_prize(entry)

func claim_ladder(game, festival := "") -> bool:
	if not solved() or not ladder_offer(game,spec,festival): return false
	var previous: Dictionary = game.profile.duplicate(true)
	var records: Dictionary = game.profile.get_or_add("score_puzzles",{})
	if records.get(spec.id,{}).get("solved",false): return true
	var payment := ladder_reward_text(game,spec,festival)
	if festival.is_empty():
		var item: String = spec.reward.get("item","")
		if item.is_empty() or not game.loot.gift(game.profile,item):
			game.change_credits(ladder_credit_prize(spec))
	else:
		var year: int = game.Ladder.festival_year(game,festival)
		game.Festivals.programme(game,festival,year)
		game.Festivals.award_activity(game,festival,year)
	records[spec.id] = {"solved":true,"payment":payment}
	if game.save() == OK: return true
	game.profile = previous
	return false

static func offered(game, entry: Dictionary) -> bool:
	if not game.story_available() or game.state.get("practice",false) or game.venue().id != entry.venue: return false
	return entry.id != game.Overseas.POSTAL_ID or game.Overseas.night(game) >= 6

static func next_offer(game) -> Dictionary:
	if not game.story_available() or game.state.get("practice",false): return {}
	var records: Dictionary = game.profile.get("score_puzzles",{})
	var current: String = game.state.get("study_at_table","")
	for entry in catalogue:
		if entry.id == game.Overseas.POSTAL_ID and current != entry.id: continue
		if offered(game,entry) and (current.is_empty() or entry.id == current) and not records.get(entry.id,{}).get("solved",false):
			return entry
	return {}

static func encounter(game, entry: Dictionary) -> bool:
	if not offered(game, entry):
		return false
	var records: Dictionary = game.profile.get_or_add("score_puzzles", {})
	if records.has(entry.id):
		return true
	records[entry.id] = {"solved":false}
	if game.save() == OK:
		return true
	records.erase(entry.id)
	return false

func claim(game) -> bool:
	var record: Dictionary = game.profile.get("score_puzzles", {}).get(spec.id, {})
	if record.is_empty() or not offered(game, spec) or not solved():
		return false
	if record.solved:
		return true
	var wallet: Dictionary = game.progress(game.state.color)
	var credits_before: int = wallet.credits
	var reward: Dictionary = spec.reward
	var added := false
	if reward.has("item"):
		added = game.QuestRewards.collectible(game,reward.item,spec.title)
		if not added:
			wallet.credits += game.credit_reward(12)
	elif reward.has("credits"):
		wallet.credits += game.credit_reward(reward.credits)
	record.solved = true
	record.payment = "%d credits (item already owned)" % game.credit_reward(12) if reward.has("item") and not added else reward_text(game, spec)
	if game.save() == OK:
		return true
	record.solved = false
	record.erase("payment")
	wallet.credits = credits_before
	if added:
		game.QuestRewards.pending(game).erase("collectible/"+str(reward.item))
	return false
