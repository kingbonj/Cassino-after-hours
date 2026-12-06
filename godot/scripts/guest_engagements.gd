extends RefCounted

var cast: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/guest_engagements.json"))
var rng := RandomNumberGenerator.new()
const PURSE := 18

func book(game) -> Dictionary:
	return game.apartment().get_or_add("engagements",{"introduced":{},"wins":{},"topics":{}})

func schedule(game) -> void:
	var state: Dictionary = game.state
	state.rare_guest = ""
	state.erase("rare_guest_night")
	state.erase("guest_played")
	state.erase("final_friend")
	if state.get("practice",false) or game.is_classic(): return
	var duel: Dictionary = state.get("visitor_duel",{})
	if (duel.is_empty() and state.level == 12) or (duel.get("tide",-1) == 3 and duel.get("round_index",-1) in [4,5]):
		var friends: Array = book(game).wins.keys().filter(func(id): return not game.Asylum.snubs(game,id))
		if not friends.is_empty() and rng.randf() < .4:
			state.final_friend = friends[rng.randi_range(0,friends.size()-1)]
	if not duel.is_empty(): return
	var visits: Dictionary = game.progress(state.color).get_or_add("guest_addresses",{})
	for id in cast:
		if cast[id].venue != game.venue().id: continue
		if not visits.has(id) or rng.randf() < .0125:
			state.rare_guest = id
			state.rare_guest_night = game.apartment().night
			state.guest_arrival = rng.randi_range(0,3)

func present(game) -> String:
	if not game.story_available() or game.state.get("practice",false): return ""
	var site: String = game.venue().id
	var id := present_at(game.state,site)
	if id.is_empty() or not game.patron_available(cast[id].name,id,true) or not game.at_night_post(cast[id].name,site): return ""
	game.progress(game.state.color).get_or_add("guest_addresses",{})[id] = true
	return id

func present_at(deal: Dictionary, site: String) -> String:
	if not deal.get("result","").is_empty() and (not deal.get("awaiting_seat",false) or deal.get("left_match",false)): return ""
	var id: String = deal.get("rare_guest","")
	if cast.has(id) and cast[id].venue == site and deal.get("social_turns",0) >= deal.get("guest_arrival",0): return id
	return ""

func waiting_rematch(game) -> String:
	if not game.story_available() or game.state.get("practice",false) or not game.state.result.is_empty() or game.state.get("guest_played",false): return ""
	var ledger := book(game)
	for id in ledger.introduced:
		if cast.has(id) and not game.Asylum.snubs(game,id) and not ledger.wins.has(id) and cast[id].venue == game.venue().id:
			return id
	return ""

func call_back(game, id: String) -> bool:
	if id == "" or waiting_rematch(game) != id: return false
	if not game.NightRoster.conflict(game,cast[id].name,game.venue().id).is_empty(): return false
	game.state.rare_guest = id
	game.state.rare_guest_night = game.apartment().night
	game.state.guest_arrival = 0
	game.NightRoster.see(game,cast[id].name,game.venue().id)
	return true

const FOLLOW_UP := {"tesla": {1:0, 2:1}, "lovecraft": {5:3}}

func topic_available(game, id: String, index: int) -> bool:
	if game.Asylum.snubs(game,id): return false
	if present(game) != id or not cast.has(id) or index < 0 or index >= cast[id].topics.size(): return false
	if game.Social.refuses(game,cast[id].name) or game.Household.distant(game,cast[id].name): return false
	var prerequisite: int = FOLLOW_UP.get(id,{}).get(index,-1)
	var heard: Dictionary = book(game).topics.get(id,{})
	return heard.has(str(index)) or prerequisite < 0 or heard.has(str(prerequisite))

func topic(game, id: String, index: int) -> bool:
	if not topic_available(game,id,index): return false
	book(game).topics.get_or_add(id,{})[str(index)] = true
	return true

const COMPARISONS = {
	"tesla":["tally","0","agnes","The dock tally gives back water in another column. Could the relief gauge do the same?","Tesla sets two cold spoons against the pipes. Only the idle one mists. “Have the fitter initial which motor was stopped. My signature alone tells you nothing about a harbour pump.” Agnes receives the readings."],
	"lovecraft":["reflection","3","maris","The Winter negative shows another room. Which window survives both exposures?","He counts the frames twice on his fingers. “The little sash above the drainpipe. I had supposed it a defect in the plate.” He draws it for Maris and dates the sketch."],
	"jeanette":["chair","1","rook","Show me the chair trick again. Where would the understudy leave a mark?","Jeanette spins the chair and steps out of her shoes. “Darling, you're watching the seat. Watch who comes back for the shoes.” Rook gets her sketch of the heel behind the curtain."],
	"therese":["carbon","3","lev","Part the two signatures as Quinn parted the account slips. Which one draws ink?","Therese puts a fresh envelope under each leaf. “My sister can call that a coincidence. The bank can explain why it charged interest on both.” She initials the dry envelope for Lev."]
}

func can_compare(game,id: String) -> bool:
	if not COMPARISONS.has(id): return false
	var row: Array = COMPARISONS[id]
	return topic_available(game,id,int(row[1])) and game.statements.learned(game,row[0]) and book(game).topics.get(id,{}).has(row[1]) and not game.circuit_file().get("guest_comparisons",{}).has(id)

func compare(game,id: String) -> bool:
	if not can_compare(game,id): return false
	var notes: Dictionary = game.circuit_file().get_or_add("guest_comparisons",{})
	notes[id] = COMPARISONS[id][2]
	if game.save() == OK: return true
	notes.erase(id)
	return false

func enter(game, id: String) -> bool:
	if cast.has(id) and game.Social.refuses(game,cast[id].name): return false
	if game.membership_due(game.venue().id) > 0: return false
	if game.fatigued(): return false
	if game.Asylum.snubs(game,id): return false
	if present(game) != id or not cast.has(id) or (game.state.turn != 0 and not game.state.get("awaiting_seat",false)) or game.state.get("guest_played",false): return false
	game.NightRoster.see(game,cast[id].name,game.venue().id)
	var paused: Dictionary = game.state
	paused.guest_played = true
	book(game).introduced[id] = true
	game.state = {"level":paused.level,"color":paused.color,"dealer":1,"sweep_scoring":true,
		"varied_route":paused.get("varied_route",false),"route_prefix":paused.get("route_prefix",0),
		"visitor_duel":{"guest":id,"paused":paused,"stake":0}}
	game.start_table()
	return true

func other_sister(id: String) -> String:
	return {"jeanette":"therese","therese":"jeanette"}.get(id,"")

func signed_slip(game, id: String) -> bool:
	return game.apartment().mail.has("guest_" + id)

func opening(game, id: String) -> String:
	if id in ["jeanette","therese"] and (not game.Asylum.book(game).is_empty() or game.Relationships.reserved_club(game)): return game.Asylum.greeting(game,id)
	if id in ["jeanette","therese"] and signed_slip(game,other_sister(id)):
		return cast[id].recognition
	if signed_slip(game,id):
		match id:
			"tesla": return "You kept me honest about that seven last time. I brought two spoons tonight. Would you like to hear what changes when the fitter throws the other switch?"
			"lovecraft": return "I ought to thank you for the last game. I was going to spend the whole evening looking at a blemish on the glass. Do tell me what you’ve been doing since."
	return cast[id].opening

func settle(game) -> void:
	var state: Dictionary = game.state
	var duel: Dictionary = state.visitor_duel
	var id: String = duel.guest
	var player: int = state.players[0].points
	var rival: int = state.players[1].points
	var won := player > rival
	state.result = "guest_win" if won else "guest_draw" if player == rival else "guest_loss"
	var text: String = cast[id].win if won else cast[id].loss
	if id in ["jeanette","therese"]:
		if signed_slip(game,other_sister(id)) or signed_slip(game,id):
			text += " " + str(cast[id].return_slip)
		else:
			text += " Without leaving her chair she puts on a pair of narrow spectacles. ‘My sister promised you a receipt,’ says Therese. Jeanette laughs through the very same mouth. Two signatures, one woman, one game." if id == "jeanette" else " She takes off her spectacles. ‘Did you miss me?’ asks Jeanette. Her hands have never left the table. Therese answers in the same breath and signs both names on a single score slip."
	var ledger := book(game)
	if won:
		var paid: Dictionary = game.profile.get_or_add("guest_purses",{})
		var purse: int = game.credit_reward(PURSE) if not paid.has(id) else 0
		game.progress(state.color).credits += purse
		paid[id] = true
		ledger.wins[id] = true
		var prize := " · +%d credits · Achievement earned: %s’s calling card" % [purse,cast[id].name] if purse else " · exhibition"
		text += "\n%s%s. You have a friend at the final table." % [cast[id].name,prize]
		var keepsake: String = game.private_games.award(game, cast[id].name)
		if keepsake != "": text += "\n" + keepsake
		game.victory_reward(cast[id].name)
	if not won:
		text += "\nThe bartender keeps a calling card. Ask the bartender to call me back on another visit, before you take your seat."
	duel.outcome = text
	game.Tide.note(game,"guest_"+id,cast[id].name+" · Signed score slip",text)

	if id in ["jeanette","therese"] and signed_slip(game,other_sister(id)) and not game.apartment().mail.has("voerman_envelope"):
		game.Tide.note(game,"voerman_envelope","An envelope from the Asylum","The Blue Note and Counting Room slips fit inside one envelope. In square handwriting: ‘If either of us owes you a favour, keep the corresponding slip.’ In the margin, in red: ‘And save us ONE chair, duckling. J.’")

func use_favour(game) -> String:
	var state: Dictionary = game.state
	var id: String = state.get("final_friend","")
	if game.Asylum.snubs(game,id) or not cast.has(id) or not book(game).wins.has(id) or state.turn != 0 or not state.result.is_empty(): return ""
	var rival: Dictionary = state.players[1]
	if rival.hand.is_empty(): return ""
	state.erase("final_friend")
	var line: String = cast[id].aid + " "
	if id in ["jeanette","therese"] and signed_slip(game,other_sister(id)):
		line += str(cast[id].rail_memory) + " "
	match id:
		"jeanette":
			var card: Dictionary = rival.hand[0]
			state.loot_reveal = {"seat":1,"id":card.id}
			line += "%s holds %s." % [rival.name,game.Rules.card_name(card)]
		"tesla":
			var move: Dictionary = game.Opponent.choose(state.table,state.players[0])
			if not move.is_empty():
				var items := PackedStringArray()
				for item in move.items: items.append(game.Rules.spoken_label(item))
				line += "%s with %s" % [str(move.type).capitalize(),game.Rules.card_name(move.card)]
				if not items.is_empty(): line += " using " + ", ".join(items)
				line += ". " + game.Strategy.advice(state,move)
		"lovecraft":
			var known: Array = game.Rules.cards_in(state.table) + state.players[0].hand
			for player in state.players: known = known + player.pile
			var missing := PackedStringArray()
			for slot in ["♦10","♠2","♠1","♥1","♦1","♣1"]:
				if not known.any(func(c): return c.id == slot): missing.append(slot)
			line += "Still unaccounted for: " + ", ".join(missing) + "." if not missing.is_empty() else "Every ace and both Cassinos are accounted for."
		"therese":
			for player in state.players:
				var spades: int = player.pile.filter(func(c): return c.suit == "♠").size()
				line += "%s: %d cards, %d spades. " % [player.name,player.pile.size(),spades]
			if state.last_capture >= 0: line += "Leftovers currently go to %s." % state.players[state.last_capture].name
	return line
