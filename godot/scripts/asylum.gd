extends RefCounted

const SWEEP_SIGHT := "Vampire sight · At the table, ! marks a play that lets your next opponent sweep. You can change your selection before playing."
const SISTERS := ["jeanette","therese"]
const SHIFTS := {0:"jeanette", 2:"therese", 3:"jeanette", 6:"therese"}
const SHIFT_HOURS := "Jeanette is in on Monday and Thursday. Therese is in on Wednesday and Sunday."
const Week = preload("res://scripts/harbour_week.gd")
const GIFTS := {"jeanette":"The bandleader’s ivory baton","therese":"The silver guest seal"}
const CLUB := "res://assets/art/asylum_club.png"
const SUITE := "res://assets/art/asylum_suite_panelled.png"
const PRIVATE := "res://assets/art/asylum_private.png"
const VACANT := "res://assets/art/asylum_vacant.png"
const ROUTE := {"site":"asylum","key":"asylum","transport":"cab","name":"A cab to the Asylum","interior":CLUB,"approach":"res://assets/art/asylum_street.png","music":"jazz","passage":["The driver cuts the engine a door early. Even through the glass you can hear the cornet. Under the brass canopy the porter keeps time with his shoe.","The cab waits while the band finishes its number. By the time your street comes into view you are still tapping out the chorus."]}
const CAST = preload("res://scripts/asylum_dialogue.gd")

static func book(game) -> Dictionary:
	return game.apartment().get("asylum",{})

static func household_turned(home: Dictionary) -> bool:
	return home.get("asylum",{}).get("sire","") in SISTERS

static func turned(game) -> bool:
	if game.Ladder.active(game):
		return ladder_night(game).get("stage","") in ["waking","accepted"]
	return household_turned(game.apartment())

static func ladder_night(game) -> Dictionary:
	return game.Ladder.book(game).get("asylum_night",{})

static func ladder_night_pending(game) -> bool:
	return ladder_night(game).get("stage","") in ["offer","consent","waking","farewell"]

static func offer_ladder_night(game, host: String) -> void:
	game.Ladder.book(game).asylum_night = {"host":host,"stage":"offer"}

static func restore_ladder_invitation(game) -> void:
	var run: Dictionary = game.Ladder.book(game)
	if run.has("asylum_night"): return
	var champion: String = run.titles.get("asylum",{}).get("champion","")
	for host: String in SISTERS:
		if game.guests.cast[host].name != champion: continue
		var lines: Dictionary = game.Ladder.asylum().after_hours[host]
		run.asylum_night = {"host":host,"stage":"letter","return_visit":true}
		run.letters.asylum_stay = {"subject":"A private invitation · "+champion,"text":lines.letter}
		return

static func advance_ladder_night(game, next: String) -> Error:
	var night := ladder_night(game)
	var stage: String = night.get("stage","")
	var allowed: Array = {"letter":["offer"],"offer":["waking","farewell"],
		"waking":["accepted"],"farewell":["declined"]}.get(stage,[])
	if game.Ladder.Story.active(game) and not night.get("return_visit",false):
		if stage == "offer": allowed = ["consent","farewell"]
		if stage == "consent": allowed = ["waking","farewell"]
	if next not in allowed or not game.Ladder.can_prepare(game): return ERR_UNAVAILABLE
	night.stage = next
	var error: Error = game.save()
	if error != OK: night.stage = stage
	return error

static func uses_blood_supply(game) -> bool:
	return not game.Ladder.active(game) and not game.state.is_empty() and not game.is_classic() and not game.state.get("practice",false) and turned(game)

# Dates are household dates, shared across decks but private to this persona.
static func feed_age(game) -> int:
	if game.Ladder.active(game) or not turned(game): return 0
	var night: int = game.apartment().night
	var last: int = book(game).get_or_add("feed_night",night)
	return maxi(0,night-last)

static func can_feed(game) -> bool:
	return uses_blood_supply(game) and (not book(game).get("ration_taken",false) or feed_age(game)>=7)

static func feed(game) -> bool:
	if not can_feed(game): return false
	var next := book(game).duplicate(true)
	next.feed_night = game.apartment().night
	next.ration_taken = true
	next.fed_point = true
	return write(game,next)

static func feed_status(game) -> String:
	if not uses_blood_supply(game): return ""
	var age := feed_age(game)
	if age>=14: return "Too weak to play. Feed at the infirmary’s free night hatch. Open every night."
	if age>=7: return "Blood due · half credit rewards. Feed at the night hatch before night %d." % (int(book(game).feed_night)+14)
	var due: int = int(book(game).feed_night)+7
	return ("Well fed · +1 Cassino point next game. " if book(game).get("fed_point",false) else "")+("First ration available tonight." if not book(game).get("ration_taken",false) else "Next ration on night %d." % due)

static func barred(game) -> bool:
	return book(game).get("estranged",false)

static func barred_persona(game,id: String) -> bool:
	return game.profile.get("apartments",{}).get(id,{}).get("asylum",{}).get("estranged",false)

static func partner(game) -> bool:
	return not game.Ladder.active(game) and turned(game) and not barred(game)

static func snubs(game,id: String) -> bool:
	return id in SISTERS and barred(game)

static func gift_use(game,item: String) -> String:
	if barred(game): return "The Asylum has barred you. You can no longer use this there."
	match item:
		GIFTS.jeanette: return "At the Asylum bandstand, speak to Nora Pym between sets to choose the band’s programme."
		GIFTS.therese: return "At the Asylum rail, speak to the gallery porter when he is there. The seal lets you read the house book."
		"The third proprietor’s key": return "At the Asylum, choose Our Rooms to enter your shared apartment upstairs."
	return ""

static func leave_family(game) -> bool:
	if not partner(game): return false
	var next := book(game).duplicate(true)
	next.estranged=true
	next.erase("bill")
	next.get_or_add("items",[]).erase("The third proprietor’s key")
	var offers: Dictionary = game.QuestRewards.pending(game)
	var key_offer: Dictionary = offers.get("gallery/key",{})
	offers.erase("gallery/key")
	var original: Dictionary=game.state
	game.state=outside_family_table(original)
	if write(game,next): return true
	if not key_offer.is_empty(): offers["gallery/key"] = key_offer
	game.state=original
	game.capture_snapshot()
	return false

# A player can have another deck (or revisit) parked at a sister’s private table.
static func outside_family_table(snapshot: Dictionary) -> Dictionary:
	var duel: Dictionary=snapshot.get("visitor_duel",{})
	if duel.has("asylum") or duel.get("guest","") in SISTERS:
		return duel.paused
	return snapshot

static func admissible_table(game, snapshot: Dictionary) -> Dictionary:
	if barred(game): return outside_family_table(snapshot)
	var duel: Dictionary = snapshot.get("visitor_duel",{})
	if duel.has("asylum") and game.Relationships.reserved_club(game): return duel.paused
	return snapshot

static func on_duty(game) -> String:
	return SHIFTS.get(Week.weekday(game.apartment().night),"")

static func hostility_bar(game) -> bool:
	if partner(game) or not owner_present(game): return false
	var owner: String = game.guests.cast[on_duty(game)].name
	return game.relationship_value(owner) == 0

static func owner_present(game) -> bool:
	var id := on_duty(game)
	return not id.is_empty() and game.at_night_post(game.guests.cast[id].name,"asylum")

static func owner_absence(game) -> String:
	if on_duty(game).is_empty(): return "Neither proprietor is in tonight. " + SHIFT_HOURS
	return "The proprietor has another engagement tonight. " + SHIFT_HOURS

static func trust(game, id: String) -> int:
	var earned: int = book(game).get("trust",{}).get(id,0)
	var previous: Dictionary = game.apartment().get("engagements",{})
	return earned + int(previous.get("wins",{}).has(id))*2 + int(previous.get("topics",{}).get(id,{}).size() >= 2)

static func discovered(game) -> bool:
	var home: Dictionary = game.apartment()
	if not book(game).is_empty() or home.mail.has("asylum_gallery") or home.mail.has("voerman_envelope"):
		return true
	if home.get("journeys",{}).get("asylum",{}).get("outbound",0) > 0:
		return true
	var contacts: Dictionary = home.get("engagements",{})
	for id in SISTERS:
		if contacts.get("introduced",{}).has(id) or contacts.get("topics",{}).has(id) or contacts.get("wins",{}).has(id):
			return true
	return false

static func invited(game) -> bool:
	if barred(game) or game.Relationships.reserved_club(game): return false
	var record := book(game)
	return record.get("invited",false) or game.apartment().mail.has("asylum_gallery") or stage(game) >= 7

static func gallery_offer(game, id: String) -> bool:
	if id not in SISTERS or barred(game) or invited(game) or game.Relationships.reserved_club(game): return false
	if not owner_present(game) or on_duty(game) != id or game.Social.refuses(game,game.guests.cast[id].name): return false
	if trust(game,id) < 2: return false
	return int(game.apartment().night) > int(book(game).get("gallery_since",{}).get(id,0))

static func give_gallery_card(game,id: String) -> bool:
	if not gallery_offer(game,id): return false
	var next := book(game).duplicate(true)
	next.invited = true
	next.gallery_sponsor = id
	return write(game,next)

static func favourite(game) -> String:
	var diff := trust(game,"jeanette") - trust(game,"therese")
	if diff == 0: return "therese" if on_duty(game) == "therese" else "jeanette"
	return "jeanette" if diff > 0 else "therese"

static func stage(game) -> int:
	return book(game).get("stage",0)

static func act(game) -> int:
	return 3 if game.tailor_progress()>=8 else 2 if game.tailor_progress()>=4 else 1

# A late start can put both commissions in the same act. The proprietor
# needs another shift to bring new business to the booth in that case.
static func next_commission_ready(game, step: int) -> bool:
	var required_act := 2 if step == 3 else 3
	if act(game) < required_act: return false
	var last := book(game)
	return int(game.apartment().night) > int(last.get("commission_night",-1)) or act(game) > int(last.get("commission_act",0))

static func lead(game) -> String:
	var record := book(game)
	if barred(game): return "Your key went back to the Voermans. You live in your old flat again. They have barred you from the Asylum for good."
	if game.Relationships.reserved_club(game) and stage(game)>=6: return "The third chair is spoken for. You can still visit the dance floor."
	if record.is_empty(): return ""
	if record.size() == 1 and record.has("address"): return "Find the brass canopy on your World Map. The dance floor opens every night."
	if partner(game): return "Your rooms, post and desk are upstairs at the Asylum. Your key opens the gallery and the house book. " + fixture_lead(game)
	if record.has("declined"): return "You kept your old life. Your seat in the private gallery is still yours."
	match stage(game):
		0: return "Ask the owner on duty about the missing encore money."
		1:
			var note := "Three encores were paid for. The band was paid for two. Nora Pym kept the request stubs in her cornet mute. Ask Nora for them between numbers at the Asylum bandstand."
			if not game.at_night_post("Nora Pym","asylum") or not game.NightRoster.busy(game,"Nora Pym","asylum").is_empty():
				var day: String = game.NightRoster.next_chat_day(game,"Nora Pym","asylum")
				if not day.is_empty(): note += " Her next usual break there is on " + day + "."
			return note
		2: return "The third stub bears the cashier’s initials. The cloakroom boy had already gone home when the money changed hands. Take the stubs to the owner in the Asylum booth to settle the band’s pay."
		3:
			if act(game)<2: return "The band has its money. Call back after the first act."
			if not next_commission_ready(game,3): return "The band has its money. Call back at the booth on a later shift. " + SHIFT_HOURS
			return "Call at the Asylum booth. The proprietor has another job for you."
		4: return "Two people claimed the same coat. Find Bess Snow on shift at the Blue Note and show her the Asylum’s half of the ticket. Use her portrait at the bar or ask the bar to find the server."
		5: return "Bess signed for her sister’s coat, but asked you to keep her address private. Take her signed ticket to the owner at the Asylum and decide where the coat can be collected safely."
		6:
			if act(game)<3: return "The coat went home. Come back after the second act for the partners’ game."
			if not next_commission_ready(game,6): return "The coat is accounted for. Visit the booth on a later shift to hear what the owners have decided. " + SHIFT_HOURS
			if not invited(game): return "Get to know the owner in the Asylum booth until she invites you to the Private Gallery."
			return "The band has been paid and the coat returned. Ask the owner in the Asylum booth about the third chair."
		7: return "Win one heads-up deal at the Asylum’s private table. Earlier exhibition wins earned their own prizes."
		8:
			if record.get("courtship_required",false): return courtship_lead(game)
			if trust(game,"jeanette") == trust(game,"therese"):
				return "Ask the proprietor on duty for the key to the upstairs rooms."
			var sponsor: String = game.guests.cast[favourite(game)].name
			return "Ask %s for the key to the upstairs rooms when she’s in." % sponsor
	return ""

static func greeting(game,id: String) -> String:
	var r := book(game)
	var lines: Dictionary = CAST.HOUSE[id]
	if snubs(game,id):
		return "I used to look forward to hearing your step. Now I wish I’d never learnt it. A traitor to your own kind, darling. Go find another chair." if id=="jeanette" else "I regret giving you my name, my key and my trust. You betrayed your own kind. Our business is concluded."
	if partner(game):
		var index := posmod(int(game.apartment().night)/2,lines.kin.size())
		return lines.kin[index] if id==r.sire else lines.family[index % lines.family.size()]
	if game.Relationships.reserved_club(game):
		var household: Dictionary = game.Relationships.find(game,game.Relationships.FAMILY)
		var who: String = game.Relationships.player_name(game,household.owner)
		return "Downstairs is for dancing, darling. Upstairs, %s is waiting for me." % who if id=="jeanette" else "The gallery is reserved. %s and I would be glad to see you at the public tables." % who
	if r.has("declined"): return lines.declined
	if trust(game,id)<0: return lines.cold
	if gallery_offer(game,id): return "Did you hear the cornet solo coming up the stairs? She’s playing for the gallery tonight. Come and hear what she does with the rests. There’s a chair beside mine." if id=="jeanette" else "I need a guest who will settle their own score at the private table. Last week a sponsor tried to collect a girl’s winnings. I remember how you spoke about the people who work here. Would you take the chair?"
	if invited(game): return lines.warm if trust(game,id)>=2 else lines.other
	if game.tailor_progress() >= 4: return lines.known
	return lines.hello

# Changes are small and confined to this career’s household. Keep the old
# dictionary until the full checkpoint, including any new honour, succeeds.
static func write(game, next: Dictionary, actor := "", delta := 0, quest_stage := false) -> bool:
	var home: Dictionary = game.apartment()
	var before: Dictionary = book(game)
	var existed := home.has("asylum")
	home.asylum = next
	for id: String in SISTERS:
		if trust(game,id) >= 2 and not before.get("invited",false):
			next.get_or_add("gallery_since",{}).get_or_add(id,home.night)
	var new_card: bool = invited(game) and not home.mail.has("asylum_gallery")
	if invited(game): next.invited = true
	if new_card:
		var sponsor: String = next.get("gallery_sponsor",favourite(game))
		var note := "The chair with the good leg is yours, duckling. Show this to the gallery porter and come play either of us when we’re in. J." if sponsor=="jeanette" else "Admit the bearer to the private Cassino gallery whenever a proprietor is in. No stake required. Therese Voerman."
		note += "\n\n" + SHIFT_HOURS
		home.mail.asylum_gallery = ["The Asylum · A gallery card",note]
	var previous_knowledge := {}
	if game.Ninth.active(game):
		var new_turning := not household_turned({"asylum":before}) and turned(game)
		var new_job: bool = before.get("stage",0) != next.get("stage",0) and next.get("stage",0) in [2,5]
		if new_turning or new_job: previous_knowledge = game.Ninth.record(game).duplicate(true)
		if new_turning:
			game.Ninth.Knowledge.receive(game,"asylum/shared_body","Both proprietors","upstairs confession")
			game.Ninth.Knowledge.receive(game,"asylum/turned","Your turning","firsthand","player","firsthand")
		if new_job:
			var id := "town/encores" if next.stage == 2 else "town/coat_claim"
			game.Ninth.Knowledge.receive(game,id,actor,"showed the original ticket")
	var relationships: Dictionary = home.get_or_add("relationships",{})
	var prior_relationship: Dictionary = relationships.get(actor,{}).duplicate(true)
	if quest_stage:
		game.award_relationship_stage(actor)
	else:
		game.record_daily_relationship(actor,delta)
	if game.save() == OK: return true
	if not actor.is_empty():
		if prior_relationship.is_empty(): relationships.erase(actor)
		else: relationships[actor] = prior_relationship
	if new_card: home.mail.erase("asylum_gallery")
	if not previous_knowledge.is_empty(): game.progress(game.state.color).ninth_seat = previous_knowledge
	if existed: home.asylum = before
	else: home.erase("asylum")
	game.capture_snapshot()
	return false

static func answer(game, id: String, topic: int, pick: int) -> bool:
	if barred(game) or not owner_present(game) or id != on_duty(game) or topic not in range(CAST.TOPICS[id].size()) or pick not in [0,1]: return false
	var next := book(game).duplicate(true)
	if id=="jeanette" and topic==1 and pick==1 and game.Relationships.reserved_club(game): return false
	var key := "%s/%d" % [id,topic]
	var heard: Dictionary = next.get_or_add("answers",{})
	if heard.has(key): return false
	heard[key] = pick
	var scores: Dictionary = next.get_or_add("trust",{})
	var approval := int(CAST.TOPICS[id][topic][3+pick*3])
	scores[id] = int(scores.get(id,0)) + approval
	var actor: String = game.guests.cast[id].name
	return write(game,next,actor,approval)

static func disclose_history(game,id: String) -> bool:
	if not game.Ninth.active(game) or not owner_present(game) or id != on_duty(game) or trust(game,id) < 4: return false
	var who: String = game.guests.cast[id].name
	if game.Social.refuses(game,who) or barred(game): return false
	var next := book(game).duplicate(true)
	var accounts: Dictionary = next.get_or_add("history_accounts",{})
	if accounts.has(id): return true
	accounts[id] = {"source":who,"channel":"private conversation at the Asylum","night":game.apartment().night,"confidence":"reported","via":""}
	return write(game,next)

static func can_show_coat_ticket(game) -> bool:
	return stage(game) == 4 and not barred(game) and game.story_available() and not game.match_in_progress() and game.venue().id == "jazz" and game.staff.crew(game).server == "Bess Snow" and game.patron_available("Bess Snow") and game.at_night_post("Bess Snow","jazz")

static func advance_job(game, expected: int, choice := "") -> bool:
	if barred(game) or stage(game)!=expected or expected not in [0,1,2,3,4,5,6]: return false
	if expected in [3,6] and not next_commission_ready(game,expected): return false
	if expected>=3 and act(game)<2 or expected==6 and (act(game)<3 or not invited(game)): return false
	if expected==1 and (not game.at_night_post("Nora Pym","asylum") or not game.NightRoster.busy(game,"Nora Pym","asylum").is_empty()): return false
	if expected==4 and not can_show_coat_ticket(game): return false
	if expected not in [1,4] and not owner_present(game): return false
	if expected in [2,5] and choice not in SISTERS: return false
	var next := book(game).duplicate(true)
	next.stage=expected+1
	if expected in [2,5]:
		next.commission_night = game.apartment().night
		next.commission_act = act(game)
		var scores: Dictionary = next.get_or_add("trust",{})
		scores[choice]=int(scores.get(choice,0))+2
		next["band" if expected==2 else "coat"]=choice
	var actor: String = "Bess Snow" if expected == 4 else "Nora Pym" if expected == 1 else game.guests.cast[choice if choice in SISTERS else on_duty(game)].name
	return write(game,next,actor,0,true)

static func can_start_gallery(game) -> bool:
	if not owner_present(game) or game.Relationships.reserved_club(game) or game.fatigued(): return false
	if game.Social.refuses(game,game.guests.cast[on_duty(game)].name): return false
	return invited(game) and game.story_available() and not game.revisit_level and not game.state.has("victory_reward") and not game.state.get("practice",false)

static func enter(game) -> bool:
	if not can_start_gallery(game): return false
	var id := on_duty(game)
	var paused: Dictionary = game.state
	game.state={"color":paused.color,"level":paused.level,"dealer":1,"sweep_scoring":true,"varied_route":paused.get("varied_route",false),"route_prefix":paused.get("route_prefix",0),
		"visitor_duel":{"asylum":id,"from_home":true,"paused":paused,"stake":0}}
	game.start_table()
	if game.save()==OK: return true
	game.state=paused
	game.capture_snapshot()
	return false

static func settle(game) -> void:
	var duel: Dictionary = game.state.visitor_duel
	var id: String = duel.asylum
	var margin: int = game.state.players[0].points-game.state.players[1].points
	game.state.result = "guest_win" if margin>0 else "guest_draw" if margin==0 else "guest_loss"
	duel.outcome = CAST.HOUSE[id].loss
	if margin<=0: return
	var r: Dictionary = game.apartment().get_or_add("asylum",{})
	var items: Array = r.get_or_add("items",[])
	duel.outcome = CAST.HOUSE[id].win
	if not items.has(GIFTS[id]) and game.QuestRewards.offer(game,"gallery",id,GIFTS[id],"Choose the band’s programme at the Asylum." if id == "jeanette" else "The gallery porter will show you the house book and its private notes.",game.guests.cast[id].name):
		game.award_relationship_stage(game.guests.cast[id].name)
		game.guests.book(game).wins[id] = true
		var scores: Dictionary = r.get_or_add("trust",{})
		scores[id]=int(scores.get(id,0))+1
		duel.outcome += " " + str(CAST.HOUSE[id].gift)
		game.progress(game.state.color).credits += game.credit_reward(8)
		duel.outcome += " The house pays your %d-credit prize." % game.credit_reward(8)
	if stage(game)==7:
		r.stage=8
		if duel.paused.get("story_revision",0) == game.Ninth.REVISION:
			r.courtship_required = true
			duel.outcome += " She turns the third chair towards you. ‘The house has seen you play. Next time, let’s talk about what we both want.’"
		else:
			duel.outcome += " She turns the third chair towards you. ‘Come upstairs when the band is through.’"

static func sponsor(game) -> String:
	return book(game).get("courtship",{}).get("sister",favourite(game))

static func courtship_lead(game) -> String:
	var date: Dictionary = book(game).get("courtship",{})
	var who: String = game.guests.cast[sponsor(game)].name
	var relationship: Dictionary = game.Relationships.current(game)
	if not relationship.is_empty():
		return "Speak with %s about your existing relationship before making plans at the Asylum." % game.Relationships.other_name(game,relationship)
	match date.get("stage",""):
		"booked":
			if supper_due(game): return "Meet %s at her booth tonight to keep your supper appointment." % who
			return "Meet %s at her booth on a later shift to keep your supper appointment." % who
		"agreed":
			if decision_available(game,"accept"): return "Ask %s at her booth about the upstairs key tonight." % who
			return "Return to %s’s booth on a later shift if you want to hear her offer about the upstairs rooms." % who
	return "Find %s at her booth in the Asylum and ask to see her after closing." % who

static func courtship_available(game) -> bool:
	var house := book(game)
	if not house.get("courtship_required",false) or stage(game) != 8 or barred(game) or turned(game) or house.has("declined") or house.has("film"): return false
	if game.Relationships.reserved_club(game) or not game.Relationships.current(game).is_empty(): return false
	var id := sponsor(game)
	return owner_present(game) and on_duty(game) == id and not game.Social.refuses(game,game.guests.cast[id].name)

static func book_supper(game) -> bool:
	if not courtship_available(game) or book(game).has("courtship"): return false
	var next := book(game).duplicate(true)
	next.courtship = {"sister":sponsor(game),"stage":"booked","night":game.apartment().night}
	return write(game,next)

static func supper_due(game) -> bool:
	var date: Dictionary = book(game).get("courtship",{})
	return date.get("stage","") == "booked" and game.apartment().night > date.night and courtship_available(game)

static func answer_supper(game, together: bool) -> bool:
	if not supper_due(game): return false
	var next := book(game).duplicate(true)
	next.courtship.stage = "agreed" if together else "friends"
	next.courtship.supper_night = game.apartment().night
	if not together: next.declined = true
	return write(game,next)

static func decision_available(game, which: String) -> bool:
	var house := book(game)
	if game.Relationships.reserved_club(game) or stage(game) != 8 or turned(game) or house.has("declined") or house.has("film"): return false
	var host := sponsor(game)
	if not owner_present(game) or host != on_duty(game): return false
	if house.get("courtship_required",false):
		var date: Dictionary = house.get("courtship",{})
		if date.get("stage","") != "agreed" or game.apartment().night <= date.get("supper_night",date.night): return false
	if which == "decline": return true
	return which == "accept" and game.Relationships.current(game).is_empty() and not game.Social.refuses(game,game.guests.cast[host].name)

static func decision(game, which: String) -> bool:
	if not decision_available(game,which): return false
	var next := book(game).duplicate(true)
	if which == "accept":
		next.chosen = sponsor(game)
		next.film = 0
	else: next.declined = true
	return write(game,next)

static func next_shot(game, current: int) -> bool:
	var next := book(game).duplicate(true)
	if game.Relationships.reserved_club(game) or next.get("film",-1)!=current: return false
	var offered_key := false
	if current+1<CAST.FILM[next.chosen].size():
		next.film=current+1
	else:
		next.sire=next.chosen
		next.feed_night=game.apartment().night
		next.erase("film")
		next.erase("chosen")
		var items: Array = next.get_or_add("items",[])
		if "The third proprietor’s key" not in items:
			offered_key = game.QuestRewards.offer(game,"gallery","key","The third proprietor’s key","The key to your shared rooms upstairs at the Asylum.",game.guests.cast[next.sire].name)
	if write(game,next): return true
	if offered_key: game.QuestRewards.pending(game).erase("gallery/key")
	return false

static func programme(game, set_id: int) -> bool:
	var next := book(game).duplicate(true)
	if barred(game) or set_id not in [0,1,2] or (not partner(game) and GIFTS.jeanette not in next.get("items",[])): return false
	next.programme=set_id
	return write(game,next)

static var material: ShaderMaterial

# The club owns the gate and the purse. Neither is the campaign player's wallet.
const SPONSOR_TERMS := {
	"contract":["Honour the signed purse.", "The porter books Nora against the sponsor’s house player in the private gallery. The sponsor will collect her winnings.",
		"The sponsor’s clerk occupies the near chair. Nora sets her cornet case down opposite him. His principal is already waiting at the pay hatch.",
		"The clerk signs for Nora’s purse. She takes the stamped score slip instead. At the next booking she lays it over the clause and insists on a copy before she plays.",
		"I rather liked the way she made him lend her his pencil for the receipt. Next time the darling can borrow mine.",
		"He collected precisely what she signed away. She’s asked for her next agreement in duplicate. I’ve had the office make her a copy."],
	"house":["Pay her entry from the house purse.", "The sponsor takes his entry money back. Nora will play the gallery champion under her own name. The house bears the stake.",
		"The gallery champion rises to pull out Nora’s chair. For once she gets to sit down while somebody else carries her instrument.",
		"The porter pays Nora directly. She counts out the price of getting her cornet valve mended. A second engagement goes into the house book beside her name.",
		"Sweetheart, you bought us a rattling good game. And a cornet solo in tune, if the man at the repair shop knows his trade.",
		"Here are the figures, love. I underlined her second booking. Even after the repair bill, our player can afford to come back."],
	"gate":["Book a public exhibition. Let her keep the gate.", "The sponsor keeps his gallery seat. Nora accepts a separate exhibition downstairs. Every paid admission goes to her.",
		"Nora sits beneath the bandstand opposite the dock league captain. Two girls from the net loft share the front stool. They paid a penny each and mean to see every card.",
		"The porter empties the door tin into Nora’s cornet case. There’s a button amongst the pennies. She sews it to her cuff. Next Thursday the net loft has reserved a whole bench.",
		"Someone paid with a button. Nora says she’ll wear it when she plays again. Remind me to come downstairs early, love. I want that front stool.",
		"Thirty-one at the door. Thirty pennies and one button. The girl at the net loft has already paid for next Thursday’s bench."]
}

const FIXTURE_HANDS := {
	"contract":["♥5","♠2","♣7","The clerk leaves the five beside Little Cassino. Nora lays down her seven. He reaches for the score slip before she has even gathered the two cards."],
	"house":["♣3","♦5","♥8","The champion has left a three and a five. Nora taps eight beats on the edge of her cornet case, then shows her eight. The champion is the first to clap."],
	"gate":["♠4","♦6","♥10","A girl on the front stool counts the four and the six on her fingers. She gets to ten just as Nora puts hers down. The whole bench comes to its feet."]
}

static func fixture_cast_ready(game) -> bool:
	for actor in ["Nora Pym","Gallery porter"]:
		if not game.at_night_post(actor,"asylum"): return false
	var booking: Dictionary = book(game).get("proprietor_fixture",{})
	return booking.get("due",-1) == game.apartment().night or game.NightRoster.busy(game,"Nora Pym","asylum").is_empty()

static func sign_fixture(game, terms: String) -> bool:
	if not partner(game) or not SPONSOR_TERMS.has(terms) or book(game).has("proprietor_fixture"): return false
	if not fixture_cast_ready(game): return false
	var next := book(game).duplicate(true)
	next.proprietor_fixture={"terms":terms,"due":int(game.apartment().night)+1,"beat":0}
	return write(game,next)

static func advance_fixture(game, expected: int) -> bool:
	if not partner(game) or expected not in [0,1] or not fixture_cast_ready(game): return false
	var next := book(game).duplicate(true)
	var fixture: Dictionary=next.get("proprietor_fixture",{})
	if fixture.get("beat",-1)!=expected or int(game.apartment().night)<int(fixture.due): return false
	fixture.beat=expected+1
	return write(game,next)

static func fixture_lead(game) -> String:
	if not partner(game): return ""
	var fixture: Dictionary=book(game).get("proprietor_fixture",{})
	if not fixture_cast_ready(game) and fixture.get("beat",0)<2: return "Look in at the gallery on Monday or Thursday, when Nora and the porter usually have time between sets."
	if fixture.is_empty(): return "Downstairs, the porter has a purse agreement for your signature."
	if fixture.beat==2: return "Nora’s paid receipt is in the house book."
	if int(game.apartment().night)<int(fixture.due): return "Nora plays next evening. Rest, then see the porter downstairs."
	return "Nora’s fixture is on. See the porter downstairs to watch her play."

static func book_bill(game, event: String) -> bool:
	var night := int(game.apartment().night)
	var next := book(game).duplicate(true)
	if not partner(game) or event not in ["dance","fixture"] or next.get("bill",{}).get("night",-1)==night: return false
	next.bill={"night":night,"event":event}
	return write(game,next)

static func bill_copy(game) -> String:
	var bill: Dictionary = book(game).get("bill",{})
	if bill.get("night",-1)!=int(game.apartment().night): return ""
	return "The late shift is dancing in its work clothes. Nobody at the door is charging admission tonight." if bill.event=="dance" else "The band plays quietly between counts. Every seat at the rail faces the wireless for tonight’s Cassino fixture."

static func playing_as_kindred(game) -> bool:
	return not game.is_classic() and not game.state.get("practice",false) and game.state.get("visitor_duel",{}).get("perspective",-1)<0 and turned(game)

static func apply_appearance(game, image: CanvasItem) -> void:
	if playing_as_kindred(game): colour_kindred(image)

static func apply_npc_appearance(game, image: CanvasItem, actor: String) -> void:
	if game.is_classic() or game.state.get("practice",false) or not game.backstories.ids.has(actor): return
	var home: Dictionary=game.profile.get("apartments",{}).get(game.backstories.ids[actor],{})
	if household_turned(home): colour_kindred(image)

static func colour_kindred(image: CanvasItem) -> void:
	if not material:
		material=ShaderMaterial.new()
		material.shader=preload("res://shaders/asylum_portrait.gdshader")
	image.material=material
