extends RefCounted

const LOCAL_OFFERS := {
	"marnie": {
		"site":"boiler", "milestone":"choice", "subject":"Marnie wants your advice about a railway pass", "actor":"Marnie Flint", "title":"The railway pass", "venue":"The Boiler Room", "button":"MARNIE’S PASS",
		"prompt":"Fellow by the railway says this pass admits one to the private rail. He wants a day’s wages for it. Would you tell me if it looks right?",
		"terms":"Take it to the bartender and check it against a passenger ticket before I pay. You can speak to me quietly, call the porter, or see where the seller goes. I’d sooner keep my name out of the paper.",
		"refusal":"All right. I’ll keep my money in my pocket for now. Ask if you want another look.",
		"accept":"Let me see the pass",
		"next":"Marnie wants you to judge the punch before she spends her wages.",
		"expired":"Marnie put the pass away when the shift ended. She kept her wages and made no report."
	},
	"leon": {
		"site":"jazz", "milestone":"recovered", "subject":"Leon needs help finding his trumpet", "actor":"Leon Bellamy", "title":"Leon’s missing trumpet", "venue":"The Blue Note", "button":"LEON’S TRUMPET",
		"prompt":"Hear the piano playing my eight bars? My horn came down with the afternoon parcels. The clerk won’t release it on a band ticket.",
		"terms":"Come to the parcels window with me. If the clerk won’t take my word, we’ll need somebody who can identify the case.",
		"refusal":"All right. Tell Pearl I can keep time with spoons if it comes to that.",
		"accept":"I’ll help find the horn",
		"next":"Leon needs someone to identify his trumpet case at the parcels window.",
		"expired":"The parcels clerk shut the window. Pearl changed the programme so the band could finish its set without the trumpet."
	},
	"mae": {
		"site":"carriage", "milestone":"route", "subject":"Mae asks you to check a disputed sweep", "actor":"Mae Orr", "title":"The disputed sweep", "venue":"The Night Mail", "button":"THE DISPUTED SWEEP",
		"prompt":"I sell the late edition. I printed a sweep in the railway cup and I’m no longer sure of it. Would you look at the hand?",
		"terms":"I can lay it out here. Start by finding the card the scorer would have had to miss. If you find it, I’ll tell you who was close enough to see.",
		"refusal":"Suit yourself. I’ll leave the cutting here until the train pulls out.",
		"accept":"Show me the hand",
		"next":"Mae wants you to check which card was still on the cloth after the disputed sweep.",
		"expired":"Mae’s deadline passed. The disputed count stayed in the printed edition."
	}
}

static func local_record(game, kind: String) -> Dictionary:
	match kind:
		"marnie": return game.Evening.book(game)
		"leon": return game.BlueNote.book(game)
		"mae": return game.NightMail.book(game)
	return {}

# These three stories open on a particular fixture evening. Meeting the train,
# chasing a missing horn or waiting for the railway seller takes one evening
# out of the host's ordinary week. A later visit uses their regular hours.
static func arrive_at_fixture(game) -> void:
	if not game.story_available() or game.revisit_level > 0 or game.state.get("practice",false): return
	var site: String = game.venue().id
	if not game.Week.open(site,game.apartment().night): return
	for kind: String in LOCAL_OFFERS:
		var offer: Dictionary = LOCAL_OFFERS[kind]
		if offer.site == site and local_pending(game,kind):
			local_record(game,kind).get_or_add("meeting_night",game.apartment().night)
			return

static func meeting_host(game,site: String,night: int) -> String:
	for kind: String in LOCAL_OFFERS:
		var offer: Dictionary = LOCAL_OFFERS[kind]
		if offer.site != site: continue
		var record := local_record(game,kind)
		if record.get("meeting_night",-1) == night and not record.has("request_closed"):
			return offer.actor
	return ""

static func local_journal(game, kind: String) -> String:
	var record := local_record(game,kind)
	var reply: String = record.get("offer_reply","")
	if reply.is_empty() and not record.get("offer_heard",false): return ""
	var offer: Dictionary = LOCAL_OFFERS[kind]
	if record.get("request_closed","") == "abandoned": return "You withdrew from "+str(offer.actor)+"’s request."
	if record.get("request_closed","") == "ignored":
		return "You dismissed " + offer.actor + "’s request. No reply was sent."
	if record.has("request_closed"):
		return offer.expired
	var direction := "At %s, visit the bar and choose %s." % [offer.venue,offer.button]
	var person: Dictionary = game.circuit_file().people.get(offer.actor,{})
	match person.get("status","alive"):
		"dead": return offer.actor + " has died. The request is closed."
		"missing", "fate_unknown": return offer.actor + " is missing. The request is on hold."
	if game.Social.refuses(game,offer.actor):
		return offer.actor + " has withdrawn the request. " + game.Social.setback(game,offer.actor)
	if not game.at_night_post(offer.actor,offer.site):
		var day: String = game.NightRoster.next_chat_day(game,offer.actor,offer.site)
		direction += " " + offer.actor + " is elsewhere tonight."
		if not day.is_empty(): direction += " Try " + day + ", their next regular evening here."
	elif not game.NightRoster.busy(game,offer.actor,offer.site).is_empty():
		direction += " " + game.NightRoster.busy(game,offer.actor,offer.site)
	if reply == "declined":
		return "You declined for now. " + direction + " Ask again before the fixture moves on."
	if reply.is_empty(): return "You heard the request. " + direction + " You haven’t agreed to help."
	if kind == "leon" and record.has("route"):
		return "At the Blue Note bar, visit the parcels window and help Leon identify his trumpet for the clerk."
	if kind == "marnie":
		if record.has("pass_checked"): return "Marnie’s pass has the luggage punch. Show her the passenger ticket before she pays. " + direction
		return "At the Boiler Room bar, ask the bartender to compare Marnie’s pass with a passenger ticket." + (" Nell can show you hers as well." if game.Evening.travelling_with_nell(game) else "")
	return offer.next + " " + direction

static func local_present(game, kind: String) -> bool:
	var offer: Dictionary = LOCAL_OFFERS[kind]
	if kind == "mae":
		var ruling: Dictionary = game.NightMail.book(game)
		if ruling.get("mae_named",false) and int(game.apartment().night) <= int(ruling.get("report_night",0)) + 1: return false
	return game.story_available() and not game.state.get("practice",false) and game.venue().id == offer.site and game.at_night_post(offer.actor,offer.site) and game.NightRoster.busy(game,offer.actor,offer.site).is_empty() and not game.playing_as(offer.actor) and not game.Social.refuses(game,offer.actor)

# Once the cutting is found, the Night Mail hearing survives venue progression.
# The pass and trumpet depend on the current fixture and the parcels window.
static func local_pending(game, kind: String) -> bool:
	var record := local_record(game,kind)
	return not record.has("request_closed") and not record.has(LOCAL_OFFERS[kind].milestone)

static func local_call(game) -> Dictionary:
	for kind: String in LOCAL_OFFERS:
		if local_present(game,kind) and local_pending(game,kind):
			var offer: Dictionary = LOCAL_OFFERS[kind]
			return {"kind":kind,"subject":offer.subject,"place":offer.venue,"record":local_record(game,kind)}
	return {}

static func hear_local_offer(game, kind: String) -> bool:
	var offer := local_call(game)
	if offer.get("kind","") != kind: return false
	var record: Dictionary = offer.record
	if record.get("offer_heard",false): return true
	record.offer_heard = true
	record.offer_circuit = game.state.color
	var offer_data: Dictionary = LOCAL_OFFERS[kind]
	var home: Dictionary = game.apartment()
	var previous_sightings: Dictionary = home.get("night_sightings",{}).duplicate(true)
	game.NightRoster.see(game,offer_data.actor,offer_data.site)
	if game.save() == OK: return true
	record.erase("offer_heard")
	record.erase("offer_circuit")
	if previous_sightings.is_empty(): home.erase("night_sightings")
	else: home.night_sightings = previous_sightings
	game.capture_snapshot()
	return false

static func reply_to_local(game, kind: String, accept: bool) -> bool:
	if not game.story_available() or game.state.get("practice",false): return false
	var offer := local_call(game)
	if offer.get("kind","") != kind: return false
	var record: Dictionary = offer.record
	var previous: String = record.get("offer_reply","")
	var answer := "accepted" if accept else "declined"
	if not record.get("offer_heard",false) or previous == answer or previous == "accepted": return false
	record.offer_reply = answer
	if game.save() == OK: return true
	if previous.is_empty(): record.erase("offer_reply")
	else: record.offer_reply = previous
	game.capture_snapshot()
	return false

static func at_venue(kind: String) -> bool:
	return kind in ["visitor","venue","marnie","leon","mae","commission"]

static func commissions(game) -> Array:
	var wallet: Dictionary = game.progress(game.state.color)
	var level := str(game.state.level)
	var callers := []
	if game.state.level == game.LEVELS: return callers
	for id in game.visitor_guests():
		var visitor: Dictionary = game.visitors.npc(id)
		if visitor.get("offer") != "quest" or id == game.persona_id(): continue
		if not game.visitors.has_offer(wallet,id,game.state.level): continue
		var meeting: Dictionary = wallet.visitors.meetings.get(level,{}).get(id,{})
		if meeting.is_empty() or meeting.get("status","open") != "open" or meeting.get("commission_declined",false): continue
		if not game.visitor_offer(id).enabled: continue
		var offers: Dictionary = wallet.visitors.offers.get_or_add(level,{})
		callers.append({"kind":"commission","subject":str(visitor.name)+" offers a commission · "+VenueStories.QUESTS[visitor.trait],"place":game.venue().name,"record":offers,"id":id})
	return callers

static func entries(game) -> Array:
	var result := []
	if not game.story_available() or game.state.get("practice",false): return result
	var level := str(game.state.level)
	var venue: String = game.venue().name
	if not (game.state.get("requests_closed",false) or game.state.get("home_departure",false) or game.state.get("filed_final",false)):
		result.append_array(commissions(game))
		var local := local_call(game)
		if not local.is_empty() and local.record.get("offer_heard",false):
			var reply: String = local.record.get("offer_reply","")
			if reply == "accepted": local.subject += " · Accepted"
			elif reply == "declined": local.subject += " · Declined for now"
			result.append(local)
		for event in game.pending_venue_events():
			result.append({"kind":"venue","subject":event.speaker+" wants a word · "+event.title,"place":venue,"record":event})
		var visitor: Dictionary = game.table_encounter()
		if visitor.get("status") == "pending" :
			result.append({"kind":"visitor","subject":game.social_actor(visitor.actor)+" wants a word · "+visitor.title,"place":venue,"record":visitor})
	if game.carbon_pending():
		result.append({"kind":"carbon","subject":"Elias and Ruth need your decision on the office copy","place":"Apartment · before the family guarantee hearing","record":game.vane_record()})
	for who in game.Following.Supporters.FANS:
		var fan: Dictionary = game.Following.Supporters.record(game,who)
		if fan.get("bond") == "awaiting" and game.apartment().night < fan.deadline:
			result.append({"kind":"fan","subject":who+" asks you to save a seat","place":"Apartment · before night %d" % fan.deadline,"record":fan,"key":"fan_fixture_"+who})
	var following: Dictionary = game.Following.book(game)
	for id in game.Following.FAVORS:
		if game.apartment().mail.has("ash_"+id) and game.Following.status(game,id) == "offered":
			result.append({"kind":"favor","subject":"An unsigned letter asks a favour · "+game.Following.FAVORS[id][1],"place":"Apartment · until the next new venue title","key":"ash_"+id,"id":id,"record":following.favors})
	return result

static func expiring(game, boundary: String) -> Array:
	var out := []
	for entry in entries(game):
		match boundary:
			"hearing":
				if entry.kind != "carbon": continue
			"rest":
				if entry.kind != "fan" or game.apartment().night + 1 < entry.record.deadline: continue
			"venue":
				if not at_venue(entry.kind) and not (entry.kind == "favor" and game.revisit_level == 0 and game.state.get("new_story_clear",false)): continue
				if entry.kind == "commission": continue
				if LOCAL_OFFERS.has(entry.kind) and entry.record.get("offer_circuit",game.state.color) != game.state.color: continue
		var key: String = str(game.state.level)+"/"+entry.kind+"/"+entry.get("id",entry.record.get("id",entry.subject))
		if not key in game.state.get("acknowledged_calls",[]): out.append({"key":key,"subject":entry.subject})
	return out

static func appointment(game, event: Dictionary) -> Dictionary:
	if event.has("lead"):
		for lead in game.social_log().leads:
			if lead.id == event.lead and lead.level == game.state.level and lead.status == "pending": return lead
	return {}

static func close_table_calls(game) -> void:
	expire_offer(game.current_event())
	var event: Dictionary = game.table_encounter()
	if event.get("status") == "pending":
		var lead := appointment(game,event)
		if not lead.is_empty(): lead.status = "missed"
		expire_offer(event)

static func dismiss(game, entry: Dictionary) -> bool:
	# Revalidate an old button before it can touch a different venue or appointment.
	if not entries(game).any(func(current): return current.kind == entry.kind and current.get("id","") == entry.get("id","") and is_same(current.record,entry.record)): return false
	var record: Dictionary = entry.record
	var before := record.duplicate(true)
	var lead := appointment(game,record) if entry.kind == "visitor" else {}
	match entry.kind:
		"marnie","leon","mae": record.request_closed = "ignored"
		"venue","visitor":
			record.status = "ignored"
			record.outcome = "The conversation passed while you played."
		"carbon": record.visit_dismissed = true
		"fan": record.bond = "missed"
		"favor": record[entry.id] = "ignored"
		"commission": record[entry.id] = false
	if not lead.is_empty(): lead.status = "missed"
	if game.save() == OK: return true
	if not lead.is_empty(): lead.status = "pending"
	record.clear()
	record.merge(before,true)
	return false

static func close_venue(game) -> void:
	if game.state.get("requests_closed",false): return
	game.state.requests_closed = true
	var level := str(game.state.level)
	if game.revisit_level == 0 and game.state.get("new_story_clear",false) and not game.state.get("home_departure",false) and not game.state.get("filed_final",false):
		for id in game.Following.FAVORS:
			if game.apartment().mail.has("ash_"+id) and game.Following.status(game,id) == "offered":
				game.Following.book(game).favors[id] = "expired"
	var local := local_call(game)
	if not local.is_empty() and local.record.get("offer_heard",false) and local.record.get("offer_circuit",game.state.color) == game.state.color:
		local.record.request_closed = "expired"
	var events: Dictionary = game.progress(game.state.color).events
	for key: String in events:
		if key.get_slice(":",0) == level: expire_offer(events[key])
	close_table_calls(game)

static func expire_offer(event: Dictionary) -> void:
	if event.get("status") == "pending":
		event.status = "expired"
		event.outcome = "The call at this venue has ended."
