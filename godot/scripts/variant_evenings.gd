extends RefCounted

const Rules = preload("res://scripts/rules.gd")
const ENTRANCE := "Reserved Tables"
# Milestone, host, invitation, letter, prize.
const INVITES = {
	"Twenty-one Point": [2,"moss","The porter's supper","The porter lets us keep the side table until the last pot goes cold. Bring your own count. First to twenty-one gets to sign the supper ledger.","1 standing"],
	"Draw": [5,"ren","After the last set","When the band packs up, I keep a pack beside the piano. Four in the hand and a fresh one on every beat. Come play me before the cleaner takes the chairs.","1 move voucher"],
	"Spade": [7,"ida","The corner scorer","My old corner man left me his pegging board. Come give it a proper outing. Sixty-one holes to the bell, and I count every spade.","1 standing"],
	"Diamond": [9,"marnie","The short pack","Found a forty-card pack in a cabinet with a false bottom. The courts were missing on purpose. Come round and I'll show you what the seven is worth.","1 move voucher"]
}
const ALTERNATE_LETTERS = {
	"osric":"The supper room has lent me a table. I used to sell books on subscription, so I know what happens when a man claims a total he can’t show. First to twenty-one. Bring a pencil.",
	"vera":"I still keep four pins in my cuff. Use one, put one back. I deal the same way on my night off. Come round after the last set and try it.",
	"gideon":"You’ve seen what a bent corner can do. We’ll use a clean pack. Bring the pegging board and we’ll see who can count the spades in plain sight.",
	"milo":"I’ve taken the courts out of the kitchen pack. Forty left. I can teach you the little game my father and I play while we wait for the last pan to dry."
}
const LESSONS = {
	"Royal": ["At my table the courts earn their keep. Have you played Royal, or shall I lay out a hand?",
		"A jack plays as 11, a queen as 12 and a king as 13. An ace stays 1. You can still take a matching rank. You can also take a group that adds to the court you play.",
		"Lay a queen on a jack and an ace to take both. To build instead, lay a five on a seven while keeping a queen in hand. The build is worth twelve, and a rival queen can take it before yours.",
		"Court values tell you what you can take. A captured queen earns no extra tally point. Sweeps still score one, and the posted conditions for beating this boss still apply."],
	"Twenty-one Point": ["Can you keep your own count to twenty-one, or shall we chalk up an example?",
		"Race to 21 across deals. Aces earn one each, the two of spades earns one, the ten of diamonds earns two, and each sweep earns one. These go on the board as you take them.",
		"Once you hold 27 cards, the three for most cards are yours. Seven spades secure the one for most spades. Any remaining majority is settled at deal end. A tied majority pays neither player.",
		"At 19, taking the ten of diamonds gets you to 21 immediately. Choose Claim Victory on your turn. Claim at 20 and you forfeit the whole match. At a deal-end count the ledger settles the result automatically."],
	"Draw": ["Do you know the draw rhythm, or shall I count you in?",
		"We start with four cards apiece and four on the table. After every play, even a trail or a build, the player who moved immediately draws one replacement while stock lasts.",
		"Watch your new card before planning your next play. Once the stock runs dry, play out your hand. Courts work at Royal values: a jack is 11, a queen 12 and a king 13. A king can gather a queen and an ace.",
		"Count at deal end: most cards earns three, most spades one, aces one each, the ten of diamonds two, the two of spades one and each sweep one. First to 21 wins. A tie at target goes to another deal."],
	"Spade": ["Ever pegged spades down a board? I can give you a practice count before the bell.",
		"Race to 61 across deals. Every captured spade scores one except the jack of spades, which scores two. There is no majority award for spades.",
		"The usual special cards still count. The two of spades earns two altogether, one for the suit and one for Little Cassino. The ace of spades likewise earns two. The ten of diamonds earns two, other aces one each, and each sweep one.",
		"These points are pegged immediately. Most cards still earns three at deal end, with nothing for a tie. A capture that gets you to 61 ends the match on the spot."],
	"Diamond": ["Do you remember the price of a seven in a short pack? I can show you where the value lies.",
		"There are forty cards, ace through ten. Four go on the table and we take three each per packet. Capture equal ranks or sums, or trail. This table allows no builds.",
		"At deal end, most cards and most diamonds each earn one. A tie pays neither player for that majority. The seven of diamonds earns one, and every sweep earns one. Big Cassino, Little Cassino and individual aces lose their usual bonuses.",
		"All four sevens, all four sixes or all four aces earn two per complete set. Taking the seven of diamonds to finish your four sevens is worth three altogether. Play across deals to 11, breaking a tied target with another deal."]
}

static func variant(state: Dictionary) -> String:
	if state.get("mode","") == "classic": return ""
	if state.get("mode","") == "ladder":
		var fixture: Dictionary = state.get("ladder_fixture",{})
		return "Royal" if fixture.get("kind","") in ["boss","occult"] or fixture.get("venue","") == "asylum" else ""
	if state.get("visitor_duel",{}).get("friendly",{}).get("rules","") == "Royal": return "Royal"
	if state.get("visitor_duel",{}).get("challenge_rules","") == "Royal": return "Royal"
	if state.has("visitor_duel"):
		return state.visitor_duel.get("variant", "Royal" if state.visitor_duel.has("tide") else "")
	return "Royal" if state.get("level",1) % 4 == 0 or state.get("title_level",0) == state.get("level",1) else ""

static func apply_rules(state: Dictionary) -> void:
	if state.get("mode","") == "classic": return
	var name := variant(state)
	if name.is_empty():
		state.erase("house")
	else:
		var extras: int = state.get("house",{}).get("joker_count",0)
		state.house = Rules.PRESETS[name][1].duplicate()
		if extras: state.house.joker_count = extras
	for seat in state.get("players",[]):
		seat.house = state.get("house",{})

static func host_id(game, name: String) -> String:
	var id: String = INVITES[name][1]
	if game.persona_id() == id:
		return {"moss":"osric","ren":"vera","ida":"gideon","marnie":"milo"}[id]
	return id

static func deliver(game) -> void:
	var home: Dictionary = game.apartment()
	var mail: Dictionary = home.mail
	var addresses: Dictionary = home.get_or_add("variant_addresses",{})
	var remaining := INVITES.keys()
	# Catch-up post from an older career sends the most recent offer first.
	remaining.reverse()
	for name in remaining:
		var spec: Array = INVITES[name]
		var key: String = "variant_" + name
		if not mail.has(key) and (game.tailor_progress() < spec[0] or (not game.profile.get("debug_career",false) and home.get("variant_delivery_night",-1) == home.night)): continue
		if not addresses.has(name):
			var level := venue_level(game,name)
			if level > 0: addresses[name] = game.venue_at(level).id
		if not mail.has(key):
			mail[key] = [spec[2],invitation_letter(game,name)]
			home.variant_delivery_night = home.night
		else:
			var host := host_id(game,name)
			if ALTERNATE_LETTERS.has(host) and str(mail[key][1]).begins_with("%s writes: “%s”" % [game.visitors.npc(host).name,spec[3]]):
				mail[key][1] = invitation_letter(game,name)

static func invitation_letter(game,name: String) -> String:
	var spec: Array = INVITES[name]
	var host := host_id(game,name)
	var who: String = game.visitors.npc(host).name
	var venue: Dictionary = game.venue_at(venue_level(game,name))
	return "%s writes: “%s”\n\n%s · %s\n%s Cassino · First win earns %s." % [who,ALTERNATE_LETTERS.get(host,spec[3]),venue.name,game.Week.hours(venue.id),name,spec[4]]

static func venue_level(game, name: String) -> int:
	var host: Dictionary = game.visitors.npc(host_id(game,name))
	var booked: String = game.apartment().get("variant_addresses",{}).get(name,"")
	var first := 0
	var reached := 0
	for i in range(1,game.LEVELS+1):
		var site: String = game.venue_at(i).id
		if site not in host.venues: continue
		if site == booked: return i
		if first==0: first=i
		if i<=game.frontier(): reached=i
	return reached if reached else first

static func postponed(game, name: String) -> bool:
	return game.lantern_closed() and game.venue_at(venue_level(game,name)).id == "speakeasy"

static func outstanding(game, name: String) -> bool:
	var home: Dictionary = game.apartment()
	return home.mail.has("variant_"+name) and not home.get("variant_wins",{}).has(name) and not home.get("declined_variants",{}).has(name)

static func booked(game, name: String) -> bool:
	var duel: Dictionary = game.state.get("visitor_duel",{})
	return game.apartment().get("variant_bookings",{}).has(name) or (duel.get("variant","") == name and not duel.has("friendly"))

static func booking_barrier(game, name: String) -> String:
	var host := host_id(game,name)
	var who: String = game.visitors.npc(host).name
	if game.Social.refuses(game,who): return "%s withdrew this invitation. %s" % [who,game.Social.setback(game,who)]
	if not game.patron_available(who,host): return "%s is unavailable. This invitation is on hold." % who
	return ""

static func record_booking(game, name: String) -> void:
	var home: Dictionary = game.apartment()
	home.get_or_add("variant_bookings",{}).get_or_add(name,home.night)
	home.read["variant_"+name] = true

static func book(game, name: String) -> bool:
	if not INVITES.has(name) or not outstanding(game,name) or booked(game,name): return false
	if not booking_barrier(game,name).is_empty(): return false
	record_booking(game,name)
	return true

static func unavailable(game,name: String, local_entry := false, requires_host := true) -> String:
	if game.apartment().get("declined_variants",{}).has(name): return "You declined this invitation."
	if not game.story_available() or (game.revisit_level and not local_entry): return "Return to your campaign before taking this invitation."
	if game.state.has("victory_reward"): return "Open your victory chest first."
	if game.state.has("film_resume"): return "Finish the current scene before taking another seat."
	if game.fatigued(): return game.Asylum.feed_status(game)
	var level := venue_level(game,name)
	if level > 0 and (local_entry or requires_host):
		var membership: String = game.membership_seat_notice(game.venue_at(level).id)
		if not membership.is_empty(): return membership
	if requires_host:
		var host := host_id(game,name)
		var who: String = game.visitors.npc(host).name
		var barrier := booking_barrier(game,name)
		if not barrier.is_empty(): return barrier
		if level > 0:
			var clash: String = game.NightRoster.conflict(game,who,game.venue_at(level).id)
			if not clash.is_empty():
				return "%s Rest at the apartment and return to %s on an open evening. Your invitation stays open." % [clash,game.venue_at(level).name]
	if postponed(game,name): return "Paper Lantern closed · Rest to play "+name
	return ""

static func accept(game, name: String, local_entry := false) -> bool:
	if not INVITES.has(name) or not unavailable(game,name,local_entry).is_empty(): return false
	if not outstanding(game,name): return false
	var paused: Dictionary = game.state
	var host: Dictionary = game.visitors.npc(host_id(game,name))
	var level := venue_level(game,name)
	if local_entry and (level < 1 or game.venue().id != game.venue_at(level).id): return false
	if local_entry: level = paused.level
	record_booking(game,name)
	game.state = {"color":paused.color,"level":level,"varied_route":paused.get("varied_route",false),"route_prefix":paused.get("route_prefix",0),"dealer":1,"sweep_scoring":true,"totals":[0,0],"goal":Rules.PRESETS[name][1].get("goal",21),
		"visitor_duel":{"variant":name,"local_entry":local_entry,"paused":paused,"id":host.id,"stake":0,"round":1}}
	game.start_table()
	return true

static func settle(game, won: bool) -> void:
	var duel: Dictionary = game.state.visitor_duel
	var name: String = duel.variant
	game.state.result = "guest_win" if won else "guest_loss"
	if duel.has("friendly"):
		duel.outcome = "Friendly match · No rewards."
		return
	game.record_other_campaign_match("wins" if won else "forfeits" if game.state.get("forfeited",false) else "losses")
	duel.outcome = "The invitation stays open for a rematch."
	if not won: return
	game.TableReactions.remember_private_win(game)
	var wins: Dictionary = game.apartment().get_or_add("variant_wins",{})
	if wins.has(name): return
	var spec: Array = INVITES[name]
	var collection: Dictionary = game.progress(game.state.color)
	var bond: Dictionary = collection.visitors.bonds.get_or_add(duel.id,{"visits":0,"regard":0,"last":""})
	bond.regard = mini(6, bond.regard + 1)
	if spec[4] == "1 standing": collection.standing += 1
	else: game.grant_advice_voucher()
	wins[name] = true
	duel.outcome = "%s awards %s." % [game.duel_opponent().name,spec[4]]
	bond.last = duel.outcome
	game.apartment().log.push_front("%s · %s" % [spec[2],duel.outcome])
