extends RefCounted

const Weekly = preload("res://scripts/weekly_routines.gd")
const WashTicket = preload("res://scripts/wash_ticket.gd")
const SHARED_PRESENCE = {"Jeanette Voerman":"Therese Voerman","Therese Voerman":"Jeanette Voerman"}

static func location(posts: Dictionary, actor: String, fallback := "") -> String:
	var key := Weekly.key(actor)
	var display := str(Weekly.Speech.PERSONAL_NAMES.get(key,actor))
	return posts.get(key,posts.get(display,posts.get(SHARED_PRESENCE.get(key,""),fallback)))

static func sightings(game) -> Dictionary:
	var home: Dictionary = game.apartment()
	var record: Dictionary = home.get("night_sightings",{})
	return record.get("places",{}) if record.get("night",-1) == home.night else {}

static func see(game, actor: String, site: String) -> bool:
	if actor.is_empty() or game.playing_as(actor): return false
	var home: Dictionary = game.apartment()
	if home.get("night_sightings",{}).get("night",-1) != home.night:
		home.night_sightings = {"night":home.night,"places":{}}
	if location(home.night_sightings.places,actor).is_empty():
		home.night_sightings.places[Weekly.key(actor)] = site
		return true
	return false

static func conflict(game, actor: String, site: String) -> String:
	var seen := location(sightings(game),actor)
	return "%s is already at another address tonight. The seat will wait for another evening." % actor if seen != "" and seen != site else ""

static func kit_opening_pending(game, route: Dictionary) -> bool:
	if route.get("story_revision",0) != game.Ninth.REVISION or route.get("level",0) != 1: return false
	if not route.get("result","").is_empty() or route.get("briefing_seen",false): return false
	var file: Dictionary = game.profile.colors.get(route.color,{}).get("circuit_file",{})
	return not file.get("films",{}).has("ninth_opening") and game.opening_contact() == "Kit" and game.Ninth.chapter_actor_willing(game,"Kit")

static func kit_opening_wait(game, route: Dictionary, site: String) -> String:
	if not kit_opening_pending(game,route): return ""
	var seen := location(sightings(game),"Kit")
	if seen == "apartment" or seen.is_empty() and kit_stays_home(game,game.apartment().night):
		return "Kit is at the apartment this evening. Meet him at %s on its next open night." % game.venue_at(1).name
	if not seen.is_empty() and seen != site:
		return "Kit is at another address this evening. Meet him at %s on its next open night." % game.venue_at(1).name
	return ""

static func kit_stays_home(game, night: int) -> bool:
	return game.Household.resident(game) == "Kit" and Weekly.resident_home(game,"Kit",night)

static func bookings(game, include_routine := true, include_sightings := true) -> Dictionary:
	var home: Dictionary = game.apartment()
	var night: int = home.night
	# A new appointment can't move someone the player has already seen tonight.
	var posts := sightings(game).duplicate() if include_sightings else {}
	var route: Dictionary = game.itinerary()
	if game.revisit_level > 0:
		var color: String = game.return_color if game.return_color != "" else route.color
		route = game.profile.colors.get(color,{}).get("snapshot",route)
	if route.is_empty(): return posts
	var wallet: Dictionary = game.profile.colors.get(route.color,{})
	var level: int = route.level
	var site: String = game.venue_on_route(level,route).id
	if not route.get("home_departure",false) and not route.get("filed_final",false) and game.Week.open(site,night):
		for rival in route.get("players",[]).slice(1):
			posts.get_or_add(rival.name,site)
		var local_host: String = game.Requests.meeting_host(game,site,night)
		if not local_host.is_empty(): posts.get_or_add(local_host,site)
		if route.get("story_revision",0) == game.Ninth.REVISION:
			var played: Dictionary = wallet.get("ninth_seat",{}).get("choices",{})
			if kit_opening_pending(game,route) and not kit_stays_home(game,night):
				posts.get_or_add("Kit",site)
			if route.get("result","") == "cleared" and not played.has(site) and game.Ninth.chapter_actor_available(game,site):
				var speaker: String = game.Ninth.chapter_actor(game,site)
				posts.get_or_add(speaker,site)
			if site == "jazz" and not played.has(site) and game.patron_available("June"):
				posts.get_or_add("June",site)
			if site == "carriage" and not played.has(site) and played.get("jazz","") == "ask_june" and game.Ninth.june_willing(game):
				posts.get_or_add("June",site)
		if site == "salon" and route.get("story_revision",0) == game.Ninth.REVISION and game.patron_available("Len") and game.circuit_person("Len").status == "alive":
			posts.get_or_add("Len",site)
		if site == "penthouse" and route.get("story_revision",0) == game.Ninth.REVISION and game.patron_available("Sylvia Crane"):
			posts.get_or_add("Sylvia Crane",site)
		if site == "casino" and route.get("story_revision",0) == game.Ninth.REVISION:
			for actor: String in game.OFF_DUTY_CONTACTS["casino"]:
				if game.patron_available(actor): posts.get_or_add(actor,site)

	var final: Dictionary = route.get("final_booking",{})
	if not final.is_empty() and final.night <= night:
		var address: String = game.venue_on_route(final.level,route).id
		if game.Week.open(address,night):
			posts.get_or_add(game.boss_at(final.level,route).name,address)
	if game.Ninth.LastCarriage.scheduled(game):
		for actor in ["Nell","Enid Rusk"]:
			if game.Ninth.LastCarriage.contact(game,actor): posts.get_or_add(actor,"carriage")
	if game.NightMail.coastal_trip(game,night): posts.get_or_add("Edna Spur","")
	if game.CellarLife.has_pier_appointment(game):
		posts.get_or_add("Nell","pier")
	var laundry: Dictionary = wallet.get("circuit_file",{}).get(WashTicket.KEY,{})
	var dropped: bool = wallet.get("journal_choices",{}).get("abandoned",{}).has(WashTicket.KEY)
	if laundry.has("order") and laundry.order_night < night and not laundry.has("finding") and not dropped and game.Week.open(WashTicket.SITE,night):
		if game.patron_available(WashTicket.OWNER) and not game.Social.refuses(game,WashTicket.OWNER):
			posts.get_or_add(WashTicket.OWNER,WashTicket.SITE)
	var rare: String = route.get("rare_guest","")
	if game.guests.cast.has(rare) and route.get("rare_guest_night",-1) == night and not route.get("guest_played",false) and game.guests.cast[rare].venue == site:
		var actor: String = game.guests.cast[rare].name
		if location(posts,actor).is_empty(): posts[actor] = site
	var shift: String = game.Asylum.on_duty(game)
	if not shift.is_empty() and game.Asylum.discovered(game) and game.Asylum.invited(game):
		var owner: String = game.guests.cast[shift].name
		if location(posts,owner).is_empty(): posts[owner] = "asylum"
	for who in game.private_games.calls(game):
		var location: String = game.private_games.address(game,who)
		if game.Week.HOURS.has(location) and not game.Week.open(location,night): continue
		if game.private_games.calls(game)[who] == "invited" and location not in ["","@home"] and not game.profile.get("private_prizes",{}).has(who):
			posts.get_or_add(who,location)
	for variant in game.Evenings.INVITES:
		if not game.Evenings.outstanding(game,variant) or not game.Evenings.booked(game,variant): continue
		var address: String = home.get("variant_addresses",{}).get(variant,"")
		if address.is_empty():
			var destination: int = game.Evenings.venue_level(game,variant)
			if destination > 0: address = game.venue_at(destination).id
		if not address.is_empty() and game.Week.open(address,night):
			var host: Dictionary = game.visitors.npc(game.Evenings.host_id(game,variant))
			posts.get_or_add(host.name,address)
	for index in game.Tide.offers(game):
		if index >= 3: continue
		var address: String = game.venue_on_route((index+1)*4,route).id if index < 2 else "service_stair"
		if game.Week.HOURS.has(address) and not game.Week.open(address,night): continue
		posts.get_or_add(game.Tide.keeper(game,index),address)
	var social: Dictionary = wallet.get("table_encounters",{})
	for lead in social.get("leads",[]):
		if lead.status == "pending" and game.Week.open(lead.venue,night):
			posts.get_or_add(game.social_actor(lead.target),lead.venue)
	for key in social.get("tables",{}):
		var event: Dictionary = social.tables[key].get("event",{})
		var step := str(key).to_int()
		if event.get("status","") == "pending" and step in range(1,game.LEVELS+1):
			var address: String = game.venue_on_route(step,route).id
			if game.Week.open(address,night): posts.get_or_add(game.social_actor(event.actor),address)
	for key in wallet.get("events",{}):
		var event: Dictionary = wallet.events[key]
		var step: int = str(key).get_slice(":",0).to_int()
		if event.get("status","") == "pending" and step in range(1,game.LEVELS+1):
			var address: String = game.venue_on_route(step,route).id
			if game.Week.open(address,night): posts.get_or_add(event.speaker,address)
	var visitor_book: Dictionary = wallet.get("visitors",{})
	for key in visitor_book.get("schedule",{}):
		if not str(key).is_valid_int(): continue
		var step := str(key).to_int()
		if step not in range(1,game.LEVELS+1): continue
		var address: String = game.venue_on_route(step,route).id
		if not game.Week.open(address,night): continue
		if step != level: continue
		for id in visitor_book.schedule[key]:
			var caller: Dictionary = game.visitors.npc(id)
			if caller.get("offer","") == "quest" and game.visitors.has_offer(wallet,id,step) and visitor_book.get("meetings",{}).get(key,{}).get(id,{}).get("status","open") == "open":
				posts.get_or_add(caller.name,address)
	var file: Dictionary = wallet.get("circuit_file",{})
	for address: String in game.Visitors.PRIVATE_MEMBERS:
		if not game.Week.open(address,night): continue
		var district: int = game.Circuit.district(address)
		var room: Dictionary = file.get("rooms",{}).get(str(district),{})
		var spec: Array = game.Circuit.ROOMS[district]
		if game.Circuit.ANNEXES.has(address):
			if room.get("local_qualifiers",{}).get(address,{}).get("invited",false) and not room.get("annexes",{}).has(address):
				posts.get_or_add(game.visitors.npc(game.Circuit.ANNEXES[address][1]).name,address)
		elif room.get("invited",false) and not file.get("evidence",{}).has(spec[4]):
			posts.get_or_add(game.visitors.npc(spec[1]).name,address)
	for who in game.Following.Supporters.FANS:
		var fan: Dictionary = game.Following.Supporters.record(game,who)
		var fixture: String = game.Following.Supporters.FANS[who].site if fan.get("bond","") == "coming" else game.Following.Supporters.away_fixture(game,who)
		if not fixture.is_empty() and game.Week.open(fixture,night): posts.get_or_add(who,fixture)
	# Working hours fill the remaining gaps, after arranged appearances.
	if game.Asylum.stage(game) == 4 and game.Week.open("jazz",night): posts.get_or_add("Bess Snow","jazz")
	if game.Asylum.partner(game):
		var booking: Dictionary = game.Asylum.book(game).get("proprietor_fixture",{})
		if booking.get("due",-1) == night and booking.get("beat",0) < 2:
			posts.get_or_add("Nora Pym","asylum")
			posts.get_or_add("Gallery porter","asylum")
	var guest: String = home.get("company",{}).get("guest","")
	if not guest.is_empty() and not Weekly.working(game,game.social_actor(guest),night): posts.get_or_add(Weekly.key(game.social_actor(guest)),"apartment")
	var guide: Dictionary = home.get("guide_call",{})
	if guide.get("night",-1) == night: posts.get_or_add(game.social_actor(guide.actor),"apartment")
	var resident: String = game.Household.resident(game)
	if not resident.is_empty() and Weekly.resident_home(game,resident,night): posts.get_or_add(Weekly.key(resident),"apartment")
	if include_routine:
		var usual: Dictionary = Weekly.all(game,night)
		var sister_bookings := {}
		for sister: String in SHARED_PRESENCE:
			if posts.has(sister): sister_bookings[sister] = posts[sister]
		for actor: String in usual:
			if SHARED_PRESENCE.has(actor) and sister_bookings.has(SHARED_PRESENCE[actor]): continue
			posts.get_or_add(actor,usual[actor])
	return posts

static func busy(game, actor: String, site: String) -> String:
	if actor == "Leon Bellamy" and site == "jazz":
		var job: Dictionary = game.apartment().get("blue_note",{})
		# The piano covers his part while the parcels clerk holds the horn.
		var at_parcels: bool = job.get("meeting_night",-1) == game.apartment().night or job.get("offer_reply","") == "accepted"
		if at_parcels and not job.has("request_closed") and not job.has("recovered"): return ""
		if job.get("night",-1) == game.apartment().night and not job.get("recovered",false): return ""
	var reason: String = Weekly.busy_reason(game,actor,game.apartment().night,site)
	if reason.is_empty(): return ""
	# A booked game can seat its opponents. That booking does not turn a
	# musician into an available conversation partner during their set.
	var day := next_chat_day(game,actor,site)
	var message := Weekly.Speech.display_name(actor) + " is too busy to talk now, come back later. " + reason
	return message if day.is_empty() else message + " Usually free to talk here on " + day + "."

static func next_chat_day(game, actor: String, site: String) -> String:
	var night := next_chat_night(game,actor,site)
	return game.Week.DAYS[game.Week.weekday(night)] if night > 0 else ""

static func next_chat_night(game, actor: String, site: String) -> int:
	var night: int = game.apartment().night
	for later in range(night+1,night+8):
		if Weekly.post(game,actor,later) == site and Weekly.busy_reason(game,actor,later,site).is_empty(): return later
	return -1

static func can_invite_home(game, actor: String) -> bool:
	# An invitation can replace ordinary leisure but cannot cancel a booking or shift.
	var posts := bookings(game,false)
	var reserved := location(posts,actor)
	if not reserved.is_empty(): return reserved == "apartment"
	return not Weekly.working(game,actor,game.apartment().night)
