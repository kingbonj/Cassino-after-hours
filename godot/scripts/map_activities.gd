extends RefCounted

const Indicators = preload("res://scripts/quest_indicators.gd")
const Crate = preload("res://scripts/cellar_investigation.gd")
const WashTicket = preload("res://scripts/wash_ticket.gd")
const ClockCase = preload("res://scripts/clock_investigation.gd")
const Ringside = preload("res://scripts/ringside_investigation.gd")
const LocalInvestigations = preload("res://scripts/local_investigations.gd")
const WorldHistory = preload("res://scripts/world_history.gd")

static func add(activities: Dictionary, site: String, detail: String, colour := Indicators.OPTIONAL, symbol := "!") -> void:
	var entries: Array = activities.get_or_add(site, [])
	var entry := {"detail":detail,"colour":colour,"symbol":symbol}
	if entry not in entries: entries.append(entry)

static func can_speak(game, actor: String, site: String) -> bool:
	return game.patron_available(actor) and not game.Social.refuses(game,actor) and game.at_night_post(actor,site) and game.NightRoster.busy(game,actor,site).is_empty()

static func campaign_decision_pending(game) -> bool:
	return game.Ninth.pending(game) and (game.state.level == game.LEVELS or game.Ninth.replies(game).any(func(option): return game.Ninth.critical_reply(game,option[0])))

static func platform_decision_pending(game) -> bool:
	return game.Ninth.LastCarriage.scheduled(game) and can_speak(game,"Nell","carriage")

static func shed_decision_pending(game) -> bool:
	var shed: Dictionary = game.Ninth.shed_offer(game)
	return shed.get("stage","") == "accepted" and game.apartment().night >= shed.due and game.Ninth.town_event_available(game,"whaling") and game.Town.host_busy(game,"whaling").is_empty()

# Existing journal and itinerary readers use only the player-facing text.
static func current(game) -> Dictionary:
	var activities := notices(game)
	for site: String in activities:
		activities[site] = activities[site].map(func(entry): return entry.detail)
	return activities

static func notices(game) -> Dictionary:
	var activities := {}
	if not game.story_available() or game.state.get("practice",false): return activities
	var home: Dictionary = game.apartment()
	var venue: String = game.venue().id
	for request in game.Requests.entries(game):
		if game.Requests.at_venue(request.kind):
			var incidental: bool = (request.kind == "visitor" and not request.record.has("lead")) or (request.kind == "venue" and request.record.get("type","") not in ["quest","help"])
			add(activities,venue,request.subject,Color.TRANSPARENT if incidental else Indicators.OPTIONAL,"" if incidental else "!")
		elif request.kind in ["carbon","fan","favor"]:
			add(activities,"apartment",request.subject+" · "+str(request.place).trim_prefix("Apartment · "),Indicators.CRITICAL if request.kind == "carbon" else Indicators.OPTIONAL)
	relationship_activities(game,activities)
	quest_activities(game,activities,venue)
	if game.Ninth.ash_meeting_open(game):
		add(activities,game.Ninth.ASH_SITE,"Ash’s invitation · Meet Lionel at the band’s service door.")
	ringside_activities(game,activities,home.night)
	local_investigation_activities(game,activities)
	for level in range(1,game.LEVELS+1):
		var ticket: Dictionary = game.ticket(level)
		if ticket.is_empty(): continue
		var site: String = game.venue_at(level).id
		var wallet: Dictionary = game.progress(ticket.color)
		var replay: Dictionary = wallet.get("return_visits",{}).get(str(ticket.level),{})
		if not replay.is_empty() and not replay.get("requests_closed",false) and not replay.get("left_match",false):
			var event: Dictionary = wallet.get("events",{}).get(replay.get("event_key",str(replay.level)),{})
			if event.get("status","") == "pending" and replay.get("players",[]).slice(1).any(func(rival): return rival.name == event.speaker):
				var quest: bool = event.get("type","") in ["quest","help"]
				add(activities,site,"%s wants a word · %s" % [event.speaker,event.title],Indicators.OPTIONAL if quest else Color.TRANSPARENT,"!" if quest else "")
		room_activity(game,activities,site,wallet.get("circuit_file",{}))
	var booking: Dictionary = game.itinerary().get("final_booking",{})
	if not booking.is_empty():
		var due: bool = home.night >= booking.night
		add(activities,game.venue_at(booking.level).id,"Booked %s · %s." % [game.public_booking_match(booking.level).to_lower(),WorldHistory.weekday_date(booking.night)],Indicators.CAMPAIGN if due else Color.TRANSPARENT,"!" if due else "")
	# These four invitations are authored lessons in regional rules.
	for name in game.Evenings.INVITES:
		if not game.Evenings.outstanding(game,name): continue
		if not home.read.has("variant_"+name) and not game.Evenings.booked(game,name): continue
		var level: int = game.Evenings.venue_level(game,name)
		if level == 0 or game.ticket(level).is_empty(): continue
		var reason: String = game.Evenings.unavailable(game,name,true)
		var detail := "Private invitation · %s Cassino." % name
		if reason != "": detail += " " + reason
		add(activities,game.venue_at(level).id,detail,Indicators.OPTIONAL if reason.is_empty() else Color.TRANSPARENT,"!" if reason.is_empty() else "")
	for index in game.Tide.offers(game):
		if index < 2:
			add(activities,game.venue_at((index+1)*4).id,"Private appointment · %s." % game.Tide.keeper(game,index))
		elif index == 2:
			add(activities,"service_stair","Private appointment · %s." % game.Tide.keeper(game,index))
		elif game.Tide.book(game).round < game.Tide.FIELD.size():
			add(activities,"tide_observatory","Private appointment · A seat at the Tide Observatory.")
	var tide: Dictionary = game.Tide.book(game)
	if tide.egg and tide.get("vestments",0) < 2:
		add(activities,"service_stair","The keeper is available for a fitting.")
	if game.SailLoft.can_visit(game):
		add(activities,"sail_loft","One-off visit · May is closing her poker room.")
	asylum_activities(game,activities)
	town_activities(game,activities)
	return activities

static func local_investigation_activities(game, activities: Dictionary) -> void:
	for id: String in LocalInvestigations.definitions():
		var case: Dictionary = LocalInvestigations.definitions()[id]
		if not LocalInvestigations.pending(game,id):
			if not LocalInvestigations.can_open(game,id): continue
			var site: String = case.owner[1]
			if not game.venue_reached(site) or not game.public_closure(site).is_empty(): continue
			var use_deputy: bool = game.playing_as(case.owner[0]) or case.get("authored_quest",false) and not LocalInvestigations.can_speak(game,case.owner[0],site)
			var actor: String = case.deputy if use_deputy else case.owner[0]
			for topic in LocalInvestigations.topics(game,actor,site,id):
				if topic.action == "offer" and not topic.get("declined",false) and (case.get("authored_quest",false) or game.ordinary_off_duty_contact(actor,site)):
					add(activities,site,case.title+" · Speak to "+actor+".")
			continue
		var sites := {case.owner[1]:{case.owner[0]:true,case.deputy:true}}
		if not case.get("conversation_only",false):
			for contact: Array in [case.account,case.amend]:
				sites.get_or_add(contact[1],{})[contact[0]] = true
			sites.get_or_add(case.proof[0],{})
		for site: String in sites:
			if not game.venue_reached(site) or not game.public_closure(site).is_empty(): continue
			for entry in LocalInvestigations.files_at(game,site,id):
				add(activities,site,case.title+" · "+str(entry.caption))
			for actor: String in sites[site]:
				for topic in LocalInvestigations.topics(game,actor,site,id):
					if topic.action not in ["offer","after"]:
						add(activities,site,case.title+" · "+str(topic.caption),Indicators.OPTIONAL,"?" if topic.action == "report" else "!")

# Inspect an existing courtship without starting it on the player's behalf.
static func relationship_activities(game, activities: Dictionary) -> void:
	var candidates: Array = game.Household.book(game).get("social_attempts",{}).keys()
	var known: Dictionary = game.apartment().get("following",{}).get("people",{})
	for actor: String in known:
		if game.Relationships.courtship(known[actor]) == "romance" and actor not in candidates: candidates.append(actor)
	if candidates.is_empty(): return
	var posts: Dictionary = game.NightRoster.bookings(game)
	for actor: String in candidates:
		var date: bool = game.Household.date_due(game,actor)
		if not date and not game.Household.proposal_pending(game,actor) and not game.Household.proposal_available(game,actor): continue
		var site: String = game.NightRoster.location(posts,actor)
		if site.is_empty() or not can_speak(game,actor,site): continue
		if site.begins_with("town_"):
			var id := site.trim_prefix("town_")
			if not game.Town.host_present(game,id) or game.Town.host(game,id) != actor or game.Town.record(game,id).get("stage",0) == 2: continue
		elif site == "apartment":
			var id: String = game.Company.book(game).guest
			if id.is_empty() or game.social_actor(id) != actor or not game.Company.can_visit_home(game,id): continue
		elif site == "service_stair" or site == "asylum":
			if not game.off_duty_contact(actor,site): continue
		elif not game.venue_reached(site) or not game.public_closure(site).is_empty():
			continue
		var detail := "%s is waiting for your date." if date else "Speak privately with %s about your future together."
		add(activities,site,detail % actor,Indicators.ROMANCE)

static func quest_activities(game, activities: Dictionary, venue: String) -> void:
	var home: Dictionary = game.apartment()
	for kind: String in game.Requests.LOCAL_OFFERS:
		var offer: Dictionary = game.Requests.LOCAL_OFFERS[kind]
		var record: Dictionary = game.Requests.local_record(game,kind)
		if offer.site == venue or not record.get("offer_heard",false) or not game.Requests.local_pending(game,kind): continue
		if can_speak(game,offer.actor,offer.site):
			add(activities,offer.site,"Open request · %s at the bar." % offer.actor)
	var cutting: Dictionary = game.NightMail.book(game)
	if cutting.has("route") and not cutting.has("request_closed") and not cutting.get("settled",false):
		if cutting.get("heard",false):
			if game.NightMail.inquiry_active(game):
				if can_speak(game,"The purser","carriage"):
					var next := "Give Arthur Beck your findings." if cutting.has("scorer_statement") else "Ask Arthur Beck what he could see from the scorer’s chair."
					add(activities,"carriage","The disputed sweep · "+next,Indicators.OPTIONAL,"?" if cutting.has("scorer_statement") else "!")
			else:
				add(activities,"carriage","The disputed sweep · Free qualifier at the Purser’s Cabin.")
		elif can_speak(game,"Leo Birch","carriage"):
			add(activities,"carriage","The disputed sweep · Show the cutting to Leo Birch in table service.")
	if game.Ninth.active(game):
		if campaign_decision_pending(game):
			add(activities,venue,"A decision awaits at the campaign table.",Indicators.CRITICAL)
		if ClockCase.pending(game):
			var shifts := ClockCase.record(game)
			if game.Week.open(ClockCase.SITE,home.night) and (not shifts.has("records") or not shifts.has("delivery")):
				add(activities,ClockCase.SITE,ClockCase.TITLE+" · "+str(ClockCase.brief(game).objective))
			elif ClockCase.can_report(game) and ClockCase.at_reading_room(game):
				add(activities,"town_reading",ClockCase.TITLE+" · "+ClockCase.REPORT,Indicators.OPTIONAL,"?")
		elif ClockCase.can_open(game) and ClockCase.at_reading_room(game):
			add(activities,"town_reading",ClockCase.TITLE+" · Speak to "+game.Town.host(game,"reading")+".")
		if game.venue_reached(Crate.SITE) and game.public_closure(Crate.SITE).is_empty():
			for actor: String in [Crate.GIVER,Crate.BAR,Crate.CASHIER,Crate.SERVER]:
				var topic := Crate.action_at(game,actor,Crate.SITE)
				if topic.get("id","") not in ["","aftermath"] and can_speak(game,actor,Crate.SITE):
					add(activities,Crate.SITE,Crate.TITLE+" · "+str(topic.question),Indicators.OPTIONAL,"?" if topic.id == "report" else "!")
		if game.venue_reached(WashTicket.SITE) and game.public_closure(WashTicket.SITE).is_empty():
			for actor: String in [WashTicket.OWNER,WashTicket.CARRIER,WashTicket.BARMAN]:
				var lead := WashTicket.action_at(game,actor,WashTicket.SITE)
				if not lead.is_empty() and lead[0] != "after":
					add(activities,WashTicket.SITE,WashTicket.TITLE+" · "+str(lead[1]),Indicators.OPTIONAL,"?" if lead[0] == "report" else "!")
		var bus: Dictionary = game.CellarLife.record(game,"bus")
		var night: int = game.apartment().night
		if bus.get("stage","") == "asked" and night >= bus.opens and night < bus.due and game.Week.open("cellar",night) and can_speak(game,"Nell","cellar"):
			add(activities,"cellar","The stop by the laundry · Nell wants to count the passengers before the depot meeting. Meet her before %s." % WorldHistory.weekday_date(bus.due),Indicators.OPTIONAL,"?")
		var dinner: Dictionary = game.CellarLife.supper(game)
		if dinner.has("due") and not dinner.has("withdrawn") and not dinner.has("choice") and night < int(dinner.due) and game.Week.open("cellar",night) and can_speak(game,"Beatrice Pike","cellar"):
			add(activities,"cellar","The sixth plate · Ask Ida for Beatrice before she orders the food. Visit before %s." % WorldHistory.weekday_date(dinner.due))
		if game.CellarLife.beatrice_meeting_available(game):
			add(activities,"cellar","The sixth plate · Meet Beatrice for tea after her shift.",Indicators.ROMANCE)
		if game.CellarLife.at_pier(game):
			add(activities,"pier","A walk to Sunset Pier · Nell is waiting at the rail.",Indicators.ROMANCE)
		if game.Tide.can_read_light_log(game):
			add(activities,"town_light","The light offshore · %s is ready to compare the old bearing." % game.Town.host(game,"light"))
		if platform_decision_pending(game):
			add(activities,"carriage","The Last Carriage · Nell is on the platform. Speak to her before taking a seat.")
			add(activities,"carriage","Your answer to Nell at the platform can close this lead.",Indicators.CRITICAL)
		if shed_decision_pending(game):
			add(activities,"town_whaling","Room for the nets · Meet May Salter at the cutting shed.",Indicators.CRITICAL)
		if game.Ninth.raid_known(game) and game.sealed_lantern_deck() == game.state.color:
			add(activities,"speakeasy",game.lantern_inquiry_note(),Indicators.CAMPAIGN)
		return
	if not home.has("lantern_raid_night"): return
	var step: int = home.get("lantern_inquiry",0)
	if step < game.LANTERN_STAGES.size():
		var site: String = game.LANTERN_STAGES[step]
		if game.venue_reached(site):
			add(activities,site,"The Lantern raid · " + ["Ask Sylvie Day about the postponed deal.","Show the half-fare to the conductor.","Show the tracing to Silas Key."][step],Indicators.CAMPAIGN)
	elif game.can_compare_lantern_receipt():
		add(activities,"apartment","The Lantern raid · Compare Silas’s dispatch with the door book.",Indicators.CAMPAIGN,"?")

static func ringside_activities(game, activities: Dictionary, night: int) -> void:
	for contact: Array in [[Ringside.IDA,Ringside.HOME],[Ringside.IVY,Ringside.RAIL],[Ringside.VI,Ringside.RAIL]]:
		if not game.Week.open(contact[1],night): continue
		var lead := Ringside.action_at(game,contact[0],contact[1])
		if not lead.is_empty() and lead[0] not in ["after","ivy_reply"]:
			add(activities,contact[1],Ringside.TITLE+" · "+lead[1]+".",Indicators.OPTIONAL,"?" if lead[0] == "report" else "!")

static func room_activity(game, activities: Dictionary, site: String, file: Dictionary) -> void:
	var district: int = game.Circuit.district(site)
	var room: Dictionary = file.get("rooms",{}).get(str(district),{})
	var spec: Array = game.Circuit.ROOMS[district]
	if game.Circuit.DISTRICTS[district][0] == site and room.get("invited",false) and not file.get("evidence",{}).has(spec[4]) and game.private_hostility(district).is_empty():
		add(activities,site,"Private table invitation · %s." % spec[0])
	if game.Circuit.ANNEXES.has(site) and not room.get("annexes",{}).has(site) and game.private_hostility(district,site).is_empty():
		var scores: Array = room.get("public",{}).get(site,[])
		var invited: bool = room.get("local_qualifiers",{}).get(site,{}).get("invited",false)
		if invited or (scores.size() == 5 and game.Circuit.median(scores) >= game.Circuit.PUBLIC_BENCHMARK[site]):
			add(activities,site,"Private room invitation · %s." % game.Circuit.ANNEXES[site][0])

static func asylum_activities(game, activities: Dictionary) -> void:
	if not game.Asylum.discovered(game) or game.Asylum.barred(game) or game.Asylum.hostility_bar(game): return
	var house: Dictionary = game.Asylum.book(game)
	var duel: Dictionary = game.state.get("visitor_duel",{})
	if duel.has("asylum"):
		add(activities,"asylum","Private gallery · Your deal with %s is reserved." % game.guests.cast[duel.asylum].name)
	elif game.Asylum.owner_present(game):
		var shift: String = game.Asylum.on_duty(game)
		var owner: String = game.guests.cast[shift].name
		var prize_due: bool = not house.get("items",[]).has(game.Asylum.GIFTS[shift])
		if game.Asylum.can_start_gallery(game) and (game.Asylum.stage(game) == 7 or prize_due):
			add(activities,"asylum","Private gallery · %s is on duty." % owner)
		if game.Asylum.decision_available(game,"accept"):
			add(activities,"asylum","Private audience · Speak to %s in her booth." % owner,Indicators.ROMANCE)
		elif game.Asylum.supper_due(game):
			add(activities,"asylum","Supper after closing · Speak to %s in her booth." % owner)
	var fixture: Dictionary = house.get("proprietor_fixture",{})
	if game.Asylum.partner(game) and game.Asylum.fixture_cast_ready(game):
		if fixture.is_empty():
			add(activities,"asylum","Nora’s first purse · The porter is waiting for your decision.",Indicators.CRITICAL)
		elif fixture.beat < 2 and game.apartment().night >= fixture.due:
			add(activities,"asylum","Nora’s Cassino fixture · Speak to the porter.")

static func town_activities(game, activities: Dictionary) -> void:
	for id: String in game.Town.sites:
		if not game.Town.discovered(game,id): continue
		var site: Dictionary = game.Town.site(game,id)
		var stage: int = game.Town.record(game,id).get("stage",0)
		if stage == 0 and game.Town.host_present(game,id) and can_speak(game,site.actor,"town_"+id):
			add(activities,"town_"+id,site.title+" · Speak to "+site.actor+".")
		elif stage == 1 and game.Town.field_available(game,id,site.target):
			add(activities,"town_"+str(site.target),"Open lead · %s." % site.field)
		elif stage == 2 and game.Town.host_present(game,id) and can_speak(game,site.actor,"town_"+id):
			add(activities,"town_"+id,"Follow-up · Speak to %s." % site.actor,Indicators.OPTIONAL,"?")
		if stage == 3 and game.Town.weekly_available(game,id):
			add(activities,"town_"+id,"Repeatable · Weekly scorecard for credits.",Indicators.REPEATABLE)
		if id == "ward":
			var ward = game.Ninth.WardCase
			if ward.records_available(game):
				add(activities,"town_ward","Ward Seven · The admissions copies are ready by the visitors’ book.")
			elif ward.action(game) == ward.REPORT and game.Town.host_busy(game,id).is_empty():
				add(activities,"town_ward","Ward Seven · Compare the accounts with %s." % site.actor,Indicators.OPTIONAL,"?")
			elif ward.action(game) == ward.INTERVIEW and game.Town.host_busy(game,id).is_empty():
				add(activities,"town_ward","Ward Seven · Speak to %s about the patient’s account." % site.actor)
			elif not game.Ninth.record(game).has("ward_visit") and game.Ninth.town_event_available(game,"ward") and game.Town.host_busy(game,id).is_empty():
				add(activities,"town_ward","Ward Seven · %s has a patient who asked for company." % site.actor)
		elif id in ["tesla","hotel","cinema"] and game.Ninth.town_event_available(game,id) and game.Town.host_busy(game,id).is_empty():
			add(activities,"town_"+id,"A decision with %s awaits." % site.actor,Indicators.CRITICAL)
		if id != "ward" and game.Town.table_available(game,id) and game.Town.record(game,id).get("win_week",-1) != game.Town.week(game):
			add(activities,"town_"+id,"Local Cassino fixture · %s has a table tonight." % site.actor,Indicators.REPEATABLE)
