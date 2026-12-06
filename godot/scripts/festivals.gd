extends RefCounted

const DATA = preload("res://data/festivals.json")
const Series = preload("res://scripts/tournament_series.gd")
const Rules = preload("res://scripts/rules.gd")
const HISTORY = preload("res://scripts/world_history.gd")
const PREFIX := "festival/"
const ART := "res://assets/art/festivals/"
const FIRST_GARMENT := 36
const ENTRY_RULE := "One new entry per evening. After a loss or missed fixture, another entry is possible if there are enough evenings left for the full competition."
const LADDER_ENTRY_LIMIT := 3
const SOUVENIR_REGIONS := {
	"big_top":Rect2(18,0,383,495),
	"floating_exchange":Rect2(420,69,426,342),
	"frost_baths":Rect2(848,48,415,386),
	"blackwater_railway":Rect2(0,524,429,292),
	"tallow_stage":Rect2(429,431,406,429),
	"lantern_cinema":Rect2(836,508,427,308),
	"low_water_pavilion":Rect2(0,864,428,347),
	"cable_house":Rect2(426,876,401,334),
	"last_oil":Rect2(853,841,390,403),
}

static func catalogue() -> Dictionary:
	return DATA.data

static func programme_cast(game, id: String) -> Array:
	var event: Dictionary = catalogue()[id]
	if not game.Ladder.active(game): return event.cast
	return event.cast.filter(func(actor): return actor.name in event.ladder_opponents)

static func entry_name(game, event: Dictionary) -> String:
	var player: String = game.persona_name()
	if not game.Ladder.active(game): return player
	return player+" (You)" if event.ladder_opponents.any(func(actor): return str(actor).nocasecmp_to(player) == 0) else player

static func part(game, id: String, year: int) -> Dictionary:
	return game.apartment().get_or_add("festivals",{}).get_or_add(key(id,year),{})

static func expire_interrupted(game) -> void:
	for edition: Dictionary in game.apartment().get("festivals",{}).values():
		if not edition.erase("in_progress"): continue
		edition.out = true
		edition.interrupted = true

static func key(id: String, year: int) -> String:
	return "%s%s/%d" % [PREFIX,id,year]

static func year_for(night: int) -> int:
	return HISTORY.date_parts(night).year

static func first_night(id: String, year: int) -> int:
	var start: Array = catalogue()[id].opening
	return HISTORY.night_for_date(year,int(start[0]),int(start[1]))

static func last_night(id: String, year: int) -> int:
	return first_night(id,year)+int(catalogue()[id].opening[2])-1

static func dates(id: String, year: int) -> String:
	return "%s to %s" % [HISTORY.date_for_night(first_night(id,year),false),HISTORY.date_for_night(last_night(id,year))]

static func open(game,id: String,year: int) -> bool:
	if game.Ladder.active(game):
		return year == game.Ladder.festival_year(game,id) and game.Ladder.festival_available(game,id)
	var night: int = game.apartment().night
	return night >= first_night(id,year) and night <= last_night(id,year)

static func due(game) -> Array:
	var night: int = game.apartment().night
	var year := year_for(night)
	var programmes := []
	for id: String in catalogue():
		var start := first_night(id,year)
		if start >= 15 and night >= start-5 and night <= last_night(id,year):
			programmes.append(key(id,year))
	return programmes

static func paper(address: String) -> Array:
	var id := address.get_slice("/",1)
	var year := int(address.get_slice("/",2))
	if not catalogue().has(id): return []
	var event: Dictionary = catalogue()[id]
	return [event.headline,event.programme+" Open "+dates(id,year)+".",event.fixture+" "+ENTRY_RULE,
		event.address+" · See the festival thread for dates and the entrance.","Bring a coat if the wind is up."]

static func read(game, address: String) -> void:
	var id := address.get_slice("/",1)
	if not catalogue().has(id): return
	var edition := part(game,id,int(address.get_slice("/",2)))
	if not edition.has("read"): edition.read = game.apartment().night

static func status(game, address: String) -> String:
	var id := address.get_slice("/",1)
	var year := int(address.get_slice("/",2))
	var record := part(game,id,year)
	if record.get("won",false): return "Completed"
	if game.apartment().night > last_night(id,year): return "Festival closed"
	return ""

static func thread(game, address: String, edition: Dictionary) -> Dictionary:
	var id := address.get_slice("/",1)
	var year := int(address.get_slice("/",2))
	var event: Dictionary = catalogue()[id]
	var heading := "%s · %d" % [event.name,year]
	var summary: String = event.summary
	var today: int = game.apartment().night
	var booked := has_booking(id,year,edition,today)
	var next_entry := next_entry_night(id,year,edition,today)
	if edition.has("attended"): summary += " You took part in the programme."
	if edition.get("won",false): summary += " You won the featured Cassino competition."
	elif edition.get("out",false): summary += " Your run in the competition has ended."
	var parts := [["Gazette programme",event.programme],["Competition",event.fixture+" "+ENTRY_RULE]]
	var dates_list := PackedStringArray()
	var published_rounds: Array = event.rounds
	var previous := -1
	for index in published_rounds.size():
		var date := first_night(id,year)+int(published_rounds[index])
		if date == previous: continue
		var label := "Quarter-finals, semi-finals and final" if event.contest == "bracket" else fixture_title(id,index)
		dates_list.append("%s · %s" % [label,HISTORY.date_for_night(date)])
		previous = date
	parts.append(["Published fixtures","\n".join(dates_list)])
	if edition.has("fixtures"):
		dates_list.clear()
		previous = -1
		for date: int in edition.fixtures:
			if date == previous: continue
			dates_list.append(HISTORY.date_for_night(date))
			previous = date
		parts.append(["Your fixture dates","\n".join(dates_list)])
	for attempt: Dictionary in edition.get("previous_attempts",[]):
		var filed := PackedStringArray()
		for result: Dictionary in attempt.results: filed.append(result_copy(result))
		parts.append(["Entry of "+HISTORY.date_for_night(attempt.night),attempt.outcome+"\n"+"\n".join(filed)])
	for act in edition.get("viewed_acts",{}):
		parts.append([event.watch,event.acts[int(act)]])
	for line: String in edition.get("substitutes",[]):
		parts.append(["The organiser’s slate",line])
	if edition.has("league"):
		var league: Dictionary = edition.league
		var standings := PackedStringArray()
		for pair in Series.rank(league,[0,1,2,3]):
			var label := " & ".join(league.pairs[pair])
			standings.append("%s · %d league pts · %+d Cassino difference" % [label,league.points.get(str(pair),0),league.margin.get(str(pair),0)])
		parts.append(["League standings","\n".join(standings)])
	if edition.has("cinema"):
		var cinema: Dictionary = edition.cinema
		for group in cinema.groups.size():
			parts.append(["Group %s standings" % Series.GROUPS[group],standings_copy(cinema,cinema.groups[group])])
		if cinema.has("finalists"):
			parts.append(["The finalists",", ".join(cinema.finalists.map(func(seat): return cinema.names[seat]))])
	if edition.has("swiss"):
		var swiss: Dictionary = edition.swiss
		parts.append(["Swiss standings",standings_copy(swiss,range(swiss.names.size()))])
	if edition.has("aggregate") and not edition.get("results",[]).is_empty():
		var aggregate: Array = edition.aggregate
		parts.append(["Two-leg aggregate","Your pair %d · Opposing pair %d" % [aggregate[0],aggregate[1]]])
	for result: Dictionary in edition.get("results",[]):
		parts.append([HISTORY.date_for_night(result.night),result_copy(result)])
	var step := "Visit %s. %s." % [event.name,dates(id,year)]
	if edition.get("won",false):
		step = "Review your prizes in the Journal."
		if today > last_night(id,year): step += " This edition has closed. Look for next year’s Gazette programme."
	elif today > last_night(id,year):
		step = "This edition has closed. Look for next year’s Gazette programme."
	elif booked and edition.has("live"):
		step = "Return to %s to resume your fixture." % event.name
	elif booked:
		step = "Take your seat at %s for %s on %s." % [event.name,fixture_title(id,edition.get("round",0)).to_lower(),HISTORY.date_for_night(fixture_night(id,year,edition))]
	elif not edition.has("entrants") and next_entry > 0:
		step += " Choose %s to enter the competition. You can also try %s or choose %s." % [event.signup,event.game,event.watch]
	else:
		if edition.get("out",false): step = "Your run has ended. "
		elif edition.has("entrants"): step = "Your fixture has passed. "
		else: step = ""
		if next_entry > 0:
			step += "Enter again at %s %s." % [event.name,"tonight" if next_entry == today else "on "+HISTORY.date_for_night(next_entry)]
		else:
			step += "There are no further entries this year. Try %s or choose %s." % [event.game,event.watch]
	return {"title":heading,"summary":summary,"objective":step,"route":"World Map → "+event.address,
		"parts":parts,"requests":[]}

static func result_copy(result: Dictionary) -> String:
	var tally := PackedStringArray()
	for seat in result.names.size():
		tally.append("%s %s" % [result.names[seat],result.scores[seat]])
	if result.get("forfeited",false): tally.append("You forfeited")
	return " · ".join(tally)

static func visit(game,id: String,year: int) -> Error:
	if not open(game,id,year): return ERR_UNAVAILABLE
	var edition := part(game,id,year)
	if edition.has("visited"): return OK
	edition.visited = game.apartment().night
	var error: Error = game.save()
	if error != OK: edition.erase("visited")
	return error

static func programme(game,id: String,year: int) -> bool:
	var edition := part(game,id,year)
	if not open(game,id,year) or edition.has("attended"): return false
	var event: Dictionary = catalogue()[id]
	edition.attended = game.apartment().night
	var index: int = event.garment
	var garments: Dictionary = game.apartment().get_or_add("garments",{})
	if not garments.get(str(index),false):
		garments[str(index)] = true
		if not game.Ladder.active(game): game.QuestRewards.offer(game,"garment",str(index),event.attire,"Choose the outfit in your apartment wardrobe.",event.name)
	game.profile.get_or_add("earned_achievements",{})[key(id,0)+"/programme"] = true
	return true

static func local_guest(game,id: String) -> String:
	var event: Dictionary = catalogue()[id]
	if game.Ladder.active(game):
		for actor: String in event.ladder_opponents:
			if event.get("locals",{}).has(actor): return actor
		return ""
	var posts: Dictionary = game.NightRoster.bookings(game,false,true)
	for actor: String in event.get("locals",{}):
		var post: String = game.NightRoster.location(posts,actor)
		var relation: String = game.backstories.ids.get(actor,"")
		if post != "" and post != id: continue
		if game.NightRoster.Weekly.working(game,actor,game.apartment().night): continue
		if game.patron_available(actor,relation) and not game.Social.refuses(game,actor): return actor
	return ""

static func keepsake_reward(id: String, year := -1) -> Dictionary:
	var event: Dictionary = catalogue().get(id,{})
	if event.is_empty(): return {}
	var souvenir := year >= 0
	var entry := {"id":key(id,year) if souvenir else PREFIX+id,"name":event.souvenir[0] if souvenir else event.legendary,
		"kind":"capture","tier":2 if souvenir else 5,"festival_art":[id,"souvenir" if souvenir else "legendary"],
		"provenance":event.ladder_souvenir_note if souvenir else "Also unlocks this design as a card back."}
	entry.merge(event.ladder_keepsake if souvenir else event.ladder_legendary)
	return entry

static func award_activity(game,id: String,year: int) -> bool:
	if game.Ladder.active(game) and not open(game,id,year): return false
	var edition := part(game,id,year)
	if edition.get("midway_paid",false): return false
	var event: Dictionary = catalogue()[id]
	edition.midway_paid = true
	game.change_credits(4)
	game.profile.get_or_add("earned_achievements",{})[key(id,0)+"/activity"] = true
	if game.Ladder.active(game): game.Ladder.award_keepsake(game,key(id,year),event.souvenir[0])
	else: game.QuestRewards.offer(game,"festival_souvenir",key(id,year),event.souvenir[0],
		event.souvenir[1]+"\nA keepsake from this edition. Find it under Journal > Collection.",event.name)
	return true

static func fixture_night(id: String,year: int,edition: Dictionary) -> int:
	if edition.has("fixtures"):
		return edition.fixtures[mini(edition.get("round",0),edition.fixtures.size()-1)]
	var rounds: Array = catalogue()[id].rounds
	return first_night(id,year)+int(rounds[mini(edition.get("round",0),rounds.size()-1)])

static func has_booking(id: String,year: int,edition: Dictionary,today: int) -> bool:
	return edition.has("entrants") and not edition.get("out",false) and not edition.get("won",false) and today <= fixture_night(id,year,edition)

static func retry_fixtures(id: String,year: int,start: int) -> Array[int]:
	var offsets: Array = catalogue()[id].rounds
	var nights := []
	for offset in offsets:
		if offset not in nights: nights.append(offset)
	var closing := last_night(id,year)
	var fixtures: Array[int] = []
	if start+nights.size()-1 > closing: return fixtures
	for offset in offsets:
		# Preserve the advertised gaps where possible. A reserve slate may run
		# the remaining rounds on successive evenings before the crew leaves.
		var last_possible := closing-(nights.size()-1-nights.find(offset))
		fixtures.append(mini(start+int(offset)-int(offsets.front()),last_possible))
	return fixtures

static func next_entry_night(id: String,year: int,edition: Dictionary,today: int) -> int:
	if edition.get("won",false) or has_booking(id,year,edition,today): return 0
	var published := fixture_night(id,year,{})
	if not edition.has("entrants") and today <= published: return published
	var results: Array = edition.get("results",[])
	var last_play: int = edition.get("played_night",0)
	if not results.is_empty(): last_play = maxi(last_play,int(results.back().night))
	var start := maxi(today,last_play+1)
	return start if not retry_fixtures(id,year,start).is_empty() else 0

static func can_enrol(id: String,year: int,edition: Dictionary,today: int) -> bool:
	var next := next_entry_night(id,year,edition,today)
	return next > 0 and (next == today or not edition.has("entrants"))

static func booked(game,id: String,year: int,edition: Dictionary) -> bool:
	if not open(game,id,year): return false
	if not game.Ladder.active(game): return has_booking(id,year,edition,game.apartment().night)
	return edition.has("entrants") and not edition.get("out",false) and not edition.get("won",false) and not edition.get("in_progress",false)

static func entries_left(edition: Dictionary) -> int:
	var used := int(edition.get("attempt",0))+int(edition.has("entrants"))
	return maxi(0,LADDER_ENTRY_LIMIT-used)

static func can_register(game,id: String,year: int,edition: Dictionary) -> bool:
	if not open(game,id,year): return false
	if not game.Ladder.active(game): return can_enrol(id,year,edition,game.apartment().night)
	return not edition.get("won",false) and (not edition.has("entrants") or edition.get("out",false)) and entries_left(edition) > 0

static func fixture_title(id: String,round: int) -> String:
	match catalogue()[id].contest:
		"cinema_groups": return "Group round %d" % (round+1) if round < 3 else "Final"
		"pavilion_pairs": return ["First leg","Second leg"][mini(round,1)]
		"cable_claim": return "Claim table"
		"oil_swiss": return "Swiss round %d" % (round+1)
		"bracket": return Series.ROUNDS[mini(round,2)]
		"pairs_league": return "Deciding deal" if round >= 3 else "Fixture %d" % (round+1)
	return "Fixture %d" % (round+1)

static func standings_copy(series: Dictionary,seats: Array) -> String:
	var rows := PackedStringArray()
	for seat in Series.rank(series,seats):
		rows.append("%s · %d pts · %+d Cassino difference" % [series.names[seat],series.points.get(str(seat),0),series.margin.get(str(seat),0)])
	return "\n".join(rows)

static func enrol(game,id: String,year: int) -> bool:
	if not open(game,id,year): return false
	var edition := part(game,id,year)
	var today: int = game.apartment().night
	if not can_register(game,id,year,edition): return false
	var ladder: bool = game.Ladder.active(game)
	if edition.has("entrants"):
		var outcome := "Run ended." if edition.get("out",false) else "Fixture missed."
		edition.get_or_add("previous_attempts",[]).append({
			"night":int(edition.get("played_night",today)) if ladder else fixture_night(id,year,{"fixtures":edition.fixtures} if edition.has("fixtures") else {}),
			"outcome":outcome,"results":edition.get("results",[]),
		})
		for field in ["entrants","out","live","round","results","bracket","cinema","swiss","league","aggregate","substitutes","interrupted"]:
			edition.erase(field)
		edition.attempt = int(edition.get("attempt",0))+1
	if not ladder and today > fixture_night(id,year,{}):
		edition.fixtures = retry_fixtures(id,year,today)
	var event: Dictionary = catalogue()[id]
	var entrants := [entry_name(game,event)]
	if ladder:
		if event.contest not in ["bracket","pairs_league","cinema_groups","oil_swiss"]:
			entrants.append_array(event.ladder_opponents)
		edition.entrants = entrants
		return true
	match event.contest:
		"diamond":
			entrants.append(event.cast[1].name)
			edition.entrants = entrants
			return true
		"pavilion_pairs":
			# Partners sit opposite one another for both dates.
			entrants.append_array([event.cast[0].name,event.cast[1].name,event.cast[2].name])
			edition.entrants = entrants
			return true
		"bracket","pairs_league","cinema_groups","oil_swiss":
			edition.entrants = entrants
			return true
	# A free local can fill one seat. The travelling cast has enough players to hold the fixture without guests.
	var bookings: Dictionary = game.NightRoster.bookings(game,false,true)
	for actor in ["Osric Bell","Suri Bellweather","Marnie Flint"]:
		if not guest_available(game,id,bookings,actor): continue
		var dates: Array = edition.get("fixtures",event.rounds.map(func(offset): return first_night(id,year)+int(offset)))
		if dates.any(func(night): return game.NightRoster.Weekly.working(game,actor,night)):
			continue
		entrants.append(actor)
		break
	for actor: Dictionary in event.cast:
		if entrants.size() >= 4: break
		entrants.append(actor.name)
	edition.entrants = entrants
	return true

static func enter_fixture(game,id: String,year: int) -> bool:
	if is_fixture(game) or game.match_save_blocked() or not open(game,id,year): return false
	var edition := part(game,id,year)
	var today: int = game.apartment().night
	var ladder: bool = game.Ladder.active(game)
	if not booked(game,id,year,edition): return false
	if not ladder and today != fixture_night(id,year,edition): return false
	if edition.has("live"):
		programme(game,id,year)
		game.state = edition.live.duplicate(true)
		return true
	var previous: Dictionary = game.profile.duplicate(true) if ladder else {}
	var event: Dictionary = catalogue()[id]
	var bookings: Dictionary = {} if ladder else game.NightRoster.bookings(game,false,true)
	if event.contest == "bracket" and not edition.has("bracket"):
		if not draw_bracket(game,id,edition,bookings): return false
	if event.contest in ["cinema_groups","oil_swiss"]:
		var field_key := "cinema" if event.contest == "cinema_groups" else "swiss"
		if not edition.has(field_key):
			var series := seed_field(game,id,bookings)
			if series.is_empty(): return false
			edition[field_key] = series
			if field_key == "cinema":
				var seats: Array = series.draw_order.filter(func(seat): return seat != 0)
				series.groups = [[0]+seats.slice(0,3),seats.slice(3)]
		var field: Dictionary = edition[field_key]
		var next_round: int = edition.get("round",0)
		var active: Array = field.finalists if field_key == "cinema" and next_round >= 3 else range(field.names.size())
		if not book_field(game,id,edition,field.names,active,bookings): return false
		var pair := []
		if field_key == "cinema":
			if next_round < 3:
				pair = Series.group_pairs(field.groups[0],next_round)[0]
			else:
				pair = field.finalists
		else:
			if field.pairs.size() == next_round:
				var ranked := Series.rank(field,range(field.names.size()))
				var pairs := swiss_pairs(ranked,field.met)
				if pairs.is_empty(): return false
				field.pairs.append(pairs)
			for pairing in field.pairs[next_round]:
				if 0 in pairing:
					pair = pairing
					break
		edition.entrants = [field.names[0],field.names[pair[0] if pair[1] == 0 else pair[1]]]
	if event.contest == "pairs_league":
		if not edition.has("league") and not open_league(game,id,year,edition,bookings): return false
		var league: Dictionary = edition.league
		var challenger: int = league.get("decider",int(edition.get("round",0))+1)
		if not book_league(game,id,edition,bookings,challenger): return false
		var rival: Array = league.pairs[challenger]
		edition.entrants = [league.pairs[0][0],rival[0],league.pairs[0][1],rival[1]]
	var names: Array = edition.entrants
	if not ladder:
		for seat in range(1,names.size()):
			var actor: String = names[seat]
			if not entrant(id,actor).is_empty(): continue
			if guest_available(game,id,bookings,actor): continue
			var series: Dictionary = edition.get("cinema",edition.get("swiss",edition.get("bracket",{})))
			var used: Array = series.get("names",names)
			if edition.has("league"):
				used = []
				for pair: Array in edition.league.pairs: used.append_array(pair)
			var reserves: Array = event.cast+event.get("reserves",[])
			var unused := reserves.filter(func(host): return not host.name in used)
			var substitute: String = unused[0].name if not unused.is_empty() else ""
			if substitute.is_empty():
				var locals := free_entrants(game,id,bookings,used)
				if locals.is_empty(): return false
				substitute = locals[0]
			names[seat] = substitute
			if not series.is_empty(): series.names[series.names.find(actor)] = substitute
			if edition.has("league"):
				for pair: Array in edition.league.pairs:
					if actor in pair: pair[pair.find(actor)] = substitute
			edition.get_or_add("substitutes",[]).append("%s took the seat held for %s." % [substitute,actor])
	var mode: String = game.profile.get("mode","campaign")
	var knockout: bool = event.contest == "knockout"
	var diamond: bool = event.contest == "diamond"
	var template: String = {"diamond":"Diamond","royal":"Royal","bracket":"Draw","cable_claim":"Twenty-one Point"}.get(event.contest,"Classic")
	var house: Dictionary = Rules.PRESETS[template][1].duplicate()
	house.merge({"deals":2 if knockout else 1,"race":diamond or (knockout and names.size()==2) or event.contest == "cable_claim","drinks":false,"template":template,
		"partners":event.contest in ["pairs_league","pavilion_pairs"],
		"festival":{"id":id,"year":year,"round":edition.get("round",0),"attempt":edition.get("attempt",0)},"festival_roster":names.slice(1),
		"quick_player":{"player_name":names[0],"registry_portrait":game.profile.get("registry_portrait",-1),"accent":game.profile.get("accent",0)}})
	edition.played_night = today
	programme(game,id,year)
	if not ladder:
		for name: String in names.slice(1):
			game.NightRoster.see(game,name,id)
	if ladder:
		edition.in_progress = true
		if game.persist_profile() != OK:
			game.profile = previous
			return false
	game.open_classic(names.size()-1,house.get("sweeps",false),true,house,true,11 if diamond else 21,event.seat)
	game.profile.mode = mode
	return true

static func capture(game) -> void:
	var contest: Dictionary = game.state.house.festival
	var id: String = contest.id
	var year: int = contest.year
	var edition := part(game,id,year)
	var state: Dictionary = game.state
	if contest.get("attempt",0) != edition.get("attempt",0) or contest.round != edition.get("round",0) or edition.get("out",false) or edition.get("won",false): return
	var forfeited: bool = state.get("left_match",false) or state.get("forfeited",false)
	if state.result != "won" and not forfeited:
		edition.live = state.duplicate(true)
		return
	edition.erase("live")
	edition.erase("in_progress")
	var scores: Array = state.totals
	var names: Array = edition.entrants
	var event: Dictionary = catalogue()[id]
	var last := 0 if forfeited else scores.find(scores.min())
	var result_names := ["%s & %s" % [names[0],names[2]],"%s & %s" % [names[1],names[3]]] if game.partnerships() else names.duplicate()
	edition.get_or_add("results",[]).append({"names":result_names,"scores":scores.duplicate(),"night":game.apartment().night,
		"forfeited":forfeited})
	var outcome_key := "forfeits" if forfeited else "losses" if scores[0] < scores.max() else "draws" if scores.count(scores[0]) > 1 else "wins"
	game.record_other_campaign_match(outcome_key,game.profile.active)
	edition.round = contest.round+1
	var outcome := "win"
	if event.contest == "cinema_groups":
		outcome = cinema_result(edition.cinema,contest.round,scores,state.house,forfeited)
	elif event.contest == "pavilion_pairs":
		var aggregate: Array = edition.get_or_add("aggregate",[0,0])
		for seat in aggregate.size(): aggregate[seat] += scores[seat]
		outcome = "out" if forfeited else "continue" if contest.round == 0 else "win" if aggregate[0] > aggregate[1] else "out"
	elif event.contest == "oil_swiss":
		outcome = swiss_result(edition.swiss,contest.round,scores,state.house,forfeited)
	elif event.contest == "pairs_league":
		var league: Dictionary = edition.league
		outcome = league_result(league,contest.round,scores,forfeited)
	elif event.contest == "bracket":
		var bracket: Dictionary = edition.bracket
		if forfeited:
			scores = [0,1]
		Series.knockout_day(bracket,scores,state.house,21)
		if bracket.complete:
			if bracket.leaders != [0]:
				edition.out = true
				return
		else:
			edition.entrants = bracket.table.map(func(index): return bracket.names[index])
			return
	else:
		var knockout: bool = event.contest == "knockout"
		if forfeited or (last == 0 if knockout else scores[0] != scores.max()):
			edition.out = true
			return
		if knockout and names.size() > 2:
			names.remove_at(last)
			return
	if outcome == "continue": return
	if outcome == "out":
		edition.out = true
		return
	edition.won = true
	var wins: Dictionary = game.profile.get_or_add("festival_legendaries",{})
	if not wins.has(id):
		wins[id] = year
		if game.Ladder.active(game): game.Ladder.award_keepsake(game,"festival/"+id,event.legendary)
		else: game.QuestRewards.offer(game,"festival_legendary",id,event.legendary,"Inspect it in your Campaign Journal collection.",event.name)
	if game.Ladder.active(game): game.profile.drink_vouchers = game.drink_vouchers()+1
	else: game.QuestRewards.offer(game,"voucher",key(id,year),event.name+" drinks voucher","Redeem at a campaign bar.",event.name)
	game.profile.get_or_add("earned_achievements",{})[key(id,0)+"/winner"] = true

static func free_entrants(game,id: String,bookings: Dictionary,excluded: Array) -> Array:
	var roster := ["Osric Bell","Suri Bellweather","Marnie Flint","Iris Dune","Milo Chen","Edith Moss",
		"Walter Reed","Hester Bloom","Hollis Park","Rose Ellis","Agnes Roe","Cress Vale","Gideon Slate",
		"Bea Finch","Lionel Ash","Moss Calder","Otto Pines","Lev Solano","Walter Reed"]
	roster.shuffle()
	var names := []
	for actor: String in roster:
		if actor in excluded or actor in names: continue
		if guest_available(game,id,bookings,actor): names.append(actor)
	return names

static func guest_available(game,id: String,bookings: Dictionary,actor: String) -> bool:
	var post: String = game.NightRoster.location(bookings,actor)
	var relation: String = game.backstories.ids.get(actor,"")
	return (post.is_empty() or post == id) and game.patron_available(actor,relation) and not game.Social.refuses(game,actor) and not game.NightRoster.Weekly.working(game,actor,game.apartment().night)

# The same night's field includes tables resolved off-screen. Reserve those seats
# too, even when a roster move changes someone else's pairing rather than yours.
static func book_field(game,id: String,edition: Dictionary,names: Array,active: Array,bookings: Dictionary) -> bool:
	if game.Ladder.active(game): return true
	var reserve: Array = catalogue()[id].get("reserves",[])
	var replacements := names.duplicate()
	var announcements := []
	for seat in active:
		if seat == 0: continue
		var actor: String = names[seat]
		if not entrant(id,actor).is_empty() or guest_available(game,id,bookings,actor): continue
		var eligible := reserve.filter(func(host): return not host.name in replacements)
		if eligible.is_empty(): return false
		var substitute: String = eligible[0].name
		replacements[seat] = substitute
		announcements.append("%s took the seat held for %s." % [substitute,actor])
	names.assign(replacements)
	for seat in active:
		if seat != 0: game.NightRoster.see(game,names[seat],id)
	if not announcements.is_empty(): edition.get_or_add("substitutes",[]).append_array(announcements)
	return true

static func open_league(game,id: String,year: int,edition: Dictionary,bookings: Dictionary) -> bool:
	var event: Dictionary = catalogue()[id]
	if game.Ladder.active(game):
		var players: Array = event.ladder_opponents
		edition.league = {"pairs":[[entry_name(game,event),players[2]],[players[0],players[4]],
			[players[1],players[5]],[players[3],players[6]]],"points":{},"margin":{},"played":{}}
		return true
	var hosts: Array = event.cast.map(func(actor): return actor.name)
	var locals := free_entrants(game,id,bookings,hosts)
	var available := locals.filter(func(actor):
		return not event.rounds.any(func(offset): return game.NightRoster.Weekly.working(game,actor,first_night(id,year)+int(offset))))
	available = available.slice(0,3)
	for actor: String in locals:
		if available.size() >= 3: break
		if not actor in available: available.append(actor)
	for reserve: Dictionary in event.get("reserves",[]):
		if available.size() >= 3: break
		available.append(reserve.name)
	if available.size() < 3: return false
	edition.league = {"pairs":[[game.persona_name(),hosts[2]],[hosts[0],available[0]],[hosts[1],available[1]],[hosts[3],available[2]]],
		"points":{},"margin":{},"played":{}}
	return true

static func book_league(game,id: String,edition: Dictionary,bookings: Dictionary,challenger: int) -> bool:
	var league: Dictionary = edition.league
	var names: Array = []
	for pair: Array in league.pairs: names.append_array(pair)
	var active := [0,1,challenger*2,challenger*2+1] if league.has("decider") else range(names.size())
	if not book_field(game,id,edition,names,active,bookings): return false
	for pair in league.pairs.size(): league.pairs[pair] = names.slice(pair*2,pair*2+2)
	return true

static func league_placement(edition: Dictionary,forfeited: bool) -> int:
	if forfeited: return edition.league.pairs.size()
	if edition.get("won",false): return 1
	if edition.league.has("decider"): return 2
	return Series.rank(edition.league,range(edition.league.pairs.size())).find(0)+1

static func league_result(league: Dictionary,round: int,scores: Array,forfeited: bool) -> String:
	if forfeited: return "out"
	if league.has("decider"): return "win" if scores[0] > scores[1] else "out"
	var rival := round+1
	var others := [1,2,3].filter(func(index): return index != rival)
	Series.award(league,[0,rival],scores,true)
	Series.award(league,others,Series.simulate({"deals":1},21,false),true)
	if round < 2: return "continue"
	var rank := Series.rank(league,[0,1,2,3])
	if rank[0] != 0 and not Series.same_rank(league,0,rank[0]): return "out"
	var tied := rank.filter(func(index): return index != 0 and Series.same_rank(league,0,index))
	if tied.is_empty(): return "win"
	league.decider = tied.pick_random()
	return "continue"

static func seed_field(game,id: String,bookings: Dictionary) -> Dictionary:
	var event: Dictionary = catalogue()[id]
	var names := [entry_name(game,event)]
	if game.Ladder.active(game):
		names.append_array(event.ladder_opponents)
	else:
		for host: Dictionary in event.cast:
			if not host.name in names: names.append(host.name)
		names.append_array(free_entrants(game,id,bookings,names).slice(0,8-names.size()))
		for host: Dictionary in event.get("reserves",[]):
			if names.size() == 8: break
			if not host.name in names: names.append(host.name)
	if names.size() != 8: return {}
	if not game.Ladder.active(game):
		for actor: String in names.slice(1):
			game.NightRoster.see(game,actor,id)
	var seeds := range(8)
	seeds.shuffle()
	return {"names":names,"draw_order":seeds,"history":[],"points":{},"margin":{},"played":{},
		"pairs":[],"met":{}}

static func draw_bracket(game,id: String,edition: Dictionary,bookings: Dictionary) -> bool:
	var field := seed_field(game,id,bookings)
	if field.is_empty(): return false
	var pairs := []
	var seeds: Array = field.draw_order
	for index in range(0,seeds.size(),2): pairs.append(seeds.slice(index,index+2))
	edition.bracket = {"names":field.names,"table":[],"history":[],"stage":1,"bracket":[pairs],"complete":false,"leaders":[]}
	Series.open_round(edition.bracket)
	edition.entrants = edition.bracket.table.map(func(index): return field.names[index])
	return true

static func cinema_result(series: Dictionary,round: int,scores: Array,house: Dictionary,forfeited: bool) -> String:
	if forfeited: return "out"
	if round >= 3: return "win" if scores[0] > scores[1] else "out"
	for group in series.groups.size():
		var pairs := Series.group_pairs(series.groups[group],round)
		file_field_round(series,pairs,scores,house,"Group %s · Round %d" % [Series.GROUPS[group],round+1])
	if round < 2: return "continue"
	series.finalists = series.groups.map(func(seats): return Series.rank(series,seats)[0])
	return "continue" if series.finalists[0] == 0 else "out"

static func swiss_result(series: Dictionary,round: int,scores: Array,house: Dictionary,forfeited: bool) -> String:
	if forfeited: return "out"
	file_field_round(series,series.pairs[round],scores,house,"Swiss round %d" % (round+1))
	if round < 2: return "continue"
	return "win" if Series.rank(series,range(series.names.size()))[0] == 0 else "out"

static func file_field_round(series: Dictionary,pairs: Array,scores: Array,house: Dictionary,label: String) -> void:
	for pair in pairs:
		var simulated: bool = not 0 in pair
		var result := Series.simulate(house,21,false) if simulated else scores.duplicate()
		if pair[1] == 0: result.reverse()
		Series.award(series,pair,result,true)
		Series.log_result(series,pair,result,label,simulated)
		series.history.back().names = pair.map(func(seat): return series.names[seat])
		series.met[pair_key(pair[0],pair[1])] = true

static func pair_key(first: int,second: int) -> String:
	return "%d/%d" % [mini(first,second),maxi(first,second)]

# Start at the top of the standings and try the nearest available seed first.
# Try the next legal opponent if a choice would leave another seat with a repeat.
static func swiss_pairs(seats: Array,met: Dictionary) -> Array:
	for index in range(1,seats.size()):
		var first: int = seats[0]
		var rival: int = seats[index]
		if met.has(pair_key(first,rival)): continue
		var pair := [first,rival]
		if seats.size() == 2: return [pair]
		var remaining := seats.slice(1)
		remaining.remove_at(index-1)
		var rest := swiss_pairs(remaining,met)
		if not rest.is_empty(): return [pair]+rest
	return []

static func tied_fixture(game) -> bool:
	var fixture: Dictionary = game.state.house.festival
	var totals: Array = game.state.totals
	var edition := part(game,fixture.id,fixture.year)
	match catalogue()[fixture.id].contest:
		"pairs_league":
			if not edition.league.has("decider"): return false
		"oil_swiss":
			return false
		"pavilion_pairs":
			if fixture.round == 0: return false
			return totals[0]+edition.aggregate[0] == totals[1]+edition.aggregate[1]
		"cinema_groups":
			if fixture.round < 3: return false
		"knockout":
			return totals.count(totals.min()) > 1
	return totals.count(totals.max()) > 1

static func is_fixture(game) -> bool:
	return game.state.get("house",{}).has("festival")

static func backdrop(id: String, stage: String) -> String:
	return ART+id+"_"+stage+".png"

static func entrant(id: String, name: String) -> Dictionary:
	var event: Dictionary = catalogue().get(id,{})
	for actor: Dictionary in event.get("cast",[])+event.get("reserves",[]):
		if actor.name == name: return actor
	return {}

static func portrait(id: String, name: String) -> Texture2D:
	return CharacterArt.festival_portrait(id,name)

static func garment_event(index: int) -> String:
	for id: String in catalogue():
		if int(catalogue()[id].garment) == index: return id
	return ""

static func artwork(id: String, kind: String) -> Texture2D:
	if not catalogue().has(id): return null
	if kind == "souvenir":
		var keepsakes := load(ART+"souvenirs.png") as Texture2D
		return atlas_region(keepsakes,SOUVENIR_REGIONS[id])
	var sheet: Texture2D = load(backdrop(id,"rewards"))
	if sheet == null: return null
	var cuts: Dictionary = catalogue()[id].get("reward_regions",{"attire":[987,22,660,830],"legendary":[212,43,503,769]})
	var region: Array = cuts[kind]
	return atlas_region(sheet,Rect2(region[0],region[1],region[2],region[3]))

static func atlas_region(sheet: Texture2D, region: Rect2) -> Texture2D:
	var crop := AtlasTexture.new()
	crop.atlas = sheet
	crop.region = region
	crop.filter_clip = true
	return crop
