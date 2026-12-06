extends RefCounted

const BUS := "The stop by the laundry"
const STOOL := "Dot’s place at the table"
const NELL := "Nell"
const DOT := "Dot Pike"
const BEATRICE := "Beatrice Pike"
const IDA := "Ida Sill"
const HETTIE := "Hettie Pike"
const FELLOWSHIP := "A seat after the shift"
const SUPPER := "The sixth plate"
const WorldHistory = preload("res://scripts/world_history.gd")

static func enabled(game) -> bool:
	return game.Ninth.active(game) and not game.state.get("practice",false)

static func record(game, story: String) -> Dictionary:
	return game.apartment().get("cellar_life",{}).get(story,{})

static func book(game) -> Dictionary:
	return game.apartment().get_or_add("cellar_life",{})

static func contact(game, actor: String) -> bool:
	if not enabled(game) or game.venue().id != "cellar" or game.match_in_progress(): return false
	return game.patron_available(actor) and not game.Social.refuses(game,actor) and game.at_night_post(actor,"cellar")

# Optional conversations. Each player remembers their own part of the argument.
static func exhibition_talk(game, actor: String) -> Array:
	if actor not in ["Alice Dyer","Elias Vane"] or not enabled(game): return []
	var site: String = game.venue().id
	if not game.off_duty_contact(actor,site) or game.match_in_progress(): return []
	var plot: Dictionary = game.Ninth.record(game)
	var choice: String = plot.choices.get("cellar","")
	var seen: Dictionary = plot.get("exhibition_talk",{}).get(actor,{})
	if choice.is_empty():
		if site != "cellar" or plot.get("public_titles",{}).has("cellar") or seen.has("opening"): return []
		if actor == "Alice Dyer":
			return ["opening","What are you reckoning on your cuff?","Seven minutes. If Pike gives us another deal, I can play it and still make the dock gate. Have you ever left a winning hand to get to work?",[
				["I’d leave. The shift’s certain money.","Me too. That’s why I asked Dot to call the time. Last Thursday I kept watching that clock and let a fellow lift my build."],
				["I’d want the last deal.","So would I. Give me a pencil. If I swap the first sling with Frank, I can play until quarter past. He gets my Saturday dinner break."]]]
		return ["opening","Why did you cross out the address on your entry?","I put my name down and the cashier waved my fee away. She recognised Father’s address. Would you hand over the sixpence anyway?",[
			["Yes. Ask her for a receipt, too.","I shall. And if I lose I’ll have bought the privilege of coming last. There’s a thing my father would never spend sixpence on."],
			["I’d take the seat. Someone still has to win it.","That was my reasoning until I saw the fellow behind me counting coppers. I’ll ask what they do if he comes up short."]]]
	if seen.has("after") or not game.Ninth.Knowledge.learned(game,"dyer/exhibition_alice"): return []
	var opponent := "Elias Vane" if actor == "Alice Dyer" else "Alice Dyer"
	if not game.patron_available(opponent): return []
	if actor == "Alice Dyer":
		var line: String = {"support_alice":"You read my dock slip right down to the foreman’s initials. I was glad of that. I can tell you exactly where I worked that afternoon. I still couldn’t tell you who sat opposite Elias.","hear_elias":"I saw you go over to the scorer with Elias. Did you want my time at the dock gate as well? I can give you that. Asking me who won that hand would be a waste of both our time.","stay_out":"You left us to settle it. We got as far as agreeing that I wanted to play. I’d have remembered getting the afternoon off. We don’t get many."}.get(choice,"")
		if line.is_empty(): return []
		return ["after","How did you leave things with Elias?",line,[
			["Would you play him now?","I’ve asked Dot to chalk our names up together. I’ve wanted a fair crack at him for months."],
			["Is this getting in the way of work?","Only when people come down to the quay to ask about it. You came to see me when I had time to answer. I appreciate that."]]]
	var line: String = {"hear_elias":"You saw my signature on that card. I wish I’d asked that scorer to read both names back. I always check the points. It never occurred to me to check who I’d played.","support_alice":"I saw Alice show you her slip. She keeps it folded in her shoe when her coat’s on the peg. I used to wonder why anybody kept a slip for half a day’s pay. I’ve stopped asking that.","stay_out":"You didn’t take a side downstairs. I thought I wanted somebody to back me up. Then I tried telling Father about it and he agreed before I’d even finished. That was worse."}.get(choice,"")
	if line.is_empty(): return []
	return ["after","Do you still have the Copper Cellar scorecard?" if site == "casino" else "What do you make of the exhibition now?",line,[
		["Would you sit opposite Alice again?","Gladly. When I play her I have to keep a taking card back. She’ll put her whole hand into a build if I give her room."],
		["What do you do when the next result goes up?","Ask the other player to read it with me before either of us signs. That much I can do."]]]

static func finish_exhibition_talk(game, actor: String, stage: String, answer: int) -> String:
	var scene := exhibition_talk(game,actor)
	if scene.is_empty() or scene[0] != stage or answer < 0 or answer >= scene[3].size(): return ""
	var before: Dictionary = game.profile.duplicate(true)
	game.Ninth.record(game).get_or_add("exhibition_talk",{}).get_or_add(actor,{})[stage] = answer
	return scene[3][answer][1] if commit(game,before) else ""

static func available(game, story: String) -> bool:
	if not record(game,story).is_empty(): return false
	match story:
		"bus": return contact(game,NELL)
		"stool":
			return contact(game,DOT) and game.patron_available(BEATRICE) and not game.Social.refuses(game,BEATRICE) and game.relationship_value(DOT) >= 6
	return false

static func start_bus(game) -> bool:
	if not available(game,"bus"): return false
	var before: Dictionary = game.profile.duplicate(true)
	var night: int = game.apartment().night
	book(game).bus = {"stage":"asked","opens":night+1,"due":night+4}
	return commit(game,before)

static func bus_ready(game) -> bool:
	var plan := record(game,"bus")
	var night: int = game.apartment().night
	return plan.get("stage","") == "asked" and night >= int(plan.opens) and night < int(plan.due) and contact(game,NELL)

static func bus_visit_dates(game) -> String:
	var plan := record(game,"bus")
	var dates := PackedStringArray()
	for night in range(maxi(plan.opens,game.apartment().night),int(plan.due)):
		if game.Week.open("cellar",night):
			dates.append("%s %s" % [game.Week.DAYS[game.Week.weekday(night)],WorldHistory.date_for_night(night,false)])
	if dates.size() > 1:
		return ", ".join(dates.slice(0,dates.size()-1)) + " or " + dates[-1]
	return ", ".join(dates)

static func settle_bus(game, choice: String) -> bool:
	if choice not in ["count","lift","alone"] or not bus_ready(game): return false
	var before: Dictionary = game.profile.duplicate(true)
	set_bus_result(game,choice)
	if choice != "alone": game.award_relationship_stage(NELL)
	return commit(game,before)

static func set_bus_result(game, choice: String) -> void:
	book(game).bus = {"stage":"settled","choice":choice,"night":game.apartment().night}
	var report := bus_outcome(choice)
	game.apartment().mail["cellar_bus"] = [BUS,report]

static func bus_outcome(choice: String) -> String:
	match choice:
		"count": return "They counted twelve of us under the lamp. The driver can stop by the laundry on late-shift nights for a fortnight. He made me promise to be there for the first run. I will be. — Nell"
		"lift": return "The depot won’t change the route. Ida’s brother agreed to take three in his van on the nights he collects the empties. I put the first name on the list. Hettie can get home with dry shoes, at least. — Nell"
		_: return "I went to the depot. They wouldn’t take a driver off another route. On Saturdays he’ll wait by the market till the last shift gets there. I’ve been telling people at the washhouse. — Nell"

static func ask_about_stool(game) -> bool:
	if not available(game,"stool"): return false
	var before: Dictionary = game.profile.duplicate(true)
	book(game).stool = {"stage":"asked"}
	return commit(game,before)

static func stool_lead(game) -> String:
	for actor in [DOT,BEATRICE]:
		if not game.patron_available(actor) or game.Social.refuses(game,actor):
			return "%s is unavailable. Dot’s turn on the scorer’s stool will have to wait." % actor
	var night: int = game.apartment().night
	var place := "At the Copper Cellar bar, choose People Here and ask Beatrice Pike to give Dot the scorer’s stool."
	if game.Week.open("cellar",night) and game.at_night_post(DOT,"cellar") and game.at_night_post(BEATRICE,"cellar"):
		return place
	for later in range(night+1,night+8):
		if game.Week.open("cellar",later) and game.NightRoster.Weekly.post(game,DOT,later) == "cellar" and game.NightRoster.Weekly.post(game,BEATRICE,later) == "cellar":
			return "Try %s, %s, when Dot and Beatrice usually share a shift. %s" % [game.Week.DAYS[game.Week.weekday(later)],WorldHistory.date_for_night(later,false),place]
	return "Wait for Dot and Beatrice to share a shift. " + place

static func stool_meeting(game) -> bool:
	return record(game,"stool").get("stage","") == "asked" and contact(game,BEATRICE)

static func settle_stool(game, choice: String) -> bool:
	if choice not in ["public","quiet","decline"] or not stool_meeting(game) or not contact(game,DOT): return false
	var before: Dictionary = game.profile.duplicate(true)
	book(game).stool = {"stage":"settled","choice":choice,"night":game.apartment().night}
	if choice != "decline": game.award_relationship_stage(DOT)
	return commit(game,before)

static func stool_outcome(choice: String) -> String:
	match choice:
		"public": return "Dot announces the score to the stairs. Beatrice starts to correct her, does the count on her fingers, and stops. After the next hand Dot asks Ida to take the cups so she can call that one, too."
		"quiet": return "After closing, Dot lays out the final again for Beatrice. ‘I can do the sums,’ she says. ‘It’s you I’m afraid of getting wrong in front of.’ Next evening Beatrice leaves her a chair beside the scorer."
		_: return "You leave the stool empty. Dot tells Ida she’ll call the practice hand herself after closing. Beatrice stays to listen from the kitchen."

static func stool_return(game) -> String:
	var story := record(game,"stool")
	if not story.has("choice") or game.apartment().night <= int(story.night): return ""
	match story.choice:
		"public": return "Ida made me call the close one again yesterday. A fellow at the back heard the first count and missed the second. I told him to come down front next time. He did."
		"quiet": return "Beatrice has me call one hand after closing. She put her back to me last night so I’d stop watching her face. I got to the total before she turned round."
	return "I asked Beatrice myself once you’d gone. She said to bring the chalk on Saturday. I think she was waiting for me to ask in my own words."

static func fellowship_ready(game) -> bool:
	if not enabled(game) or not game.at_private_room(0) or game.match_in_progress(): return false
	var societies: Dictionary = game.Ninth.record(game).societies
	return societies.has("0") and game.apartment().night > int(societies["0"]) and not game.Harbour.away(game) and game.patron_available("Hettie Pike") and not game.Social.refuses(game,"Hettie Pike") and game.at_night_post("Hettie Pike",game.venue().id)

static func choose_fellowship(game, choice: String) -> bool:
	if not fellowship_ready(game) or not record(game,"fellowship").is_empty() or choice not in ["early","late"]: return false
	var before: Dictionary = game.profile.duplicate(true)
	book(game).fellowship = {"stage":"agreed","choice":choice,"night":game.apartment().night}
	game.NightRoster.see(game,"Hettie Pike",game.venue().id)
	game.award_relationship_stage("Hettie Pike")
	return commit(game,before)

static func fellowship_outcome(choice: String) -> String:
	if choice == "late":
		return "We played after the washing cooled. Two women who’ve never been able to make the early game sat through to the count. The kitchen agreed to leave us a kettle on Thursdays."
	return "We kept the early game. Dev takes this week’s score down to the laundry so they can lay it out at supper. The woman who runs our copper says she’ll send him back if he leaves the last play off again."

static func supper(game) -> Dictionary:
	return game.Ninth.record(game).get("cellar_supper",{})

static func tea(game) -> Dictionary:
	return record(game,"tea")

static func restore_tea(game) -> void:
	if not tea(game).is_empty(): return
	# Earlier saves put the date in the supper for the circuit where it began.
	var appointment := {}
	for route: Dictionary in game.profile.colors.values():
		var dinner: Dictionary = route.get("ninth_seat",{}).get("cellar_supper",{})
		if int(dinner.get("date_night",-1)) <= int(appointment.get("date_night",-1)): continue
		appointment = {"date_night":dinner.date_night}
		if dinner.has("date"): appointment.date = dinner.date
	if not appointment.is_empty(): book(game).tea = appointment

static func supper_contact(game) -> bool:
	return contact(game,BEATRICE) and game.Week.open("cellar",game.apartment().night)

static func supper_stage(game) -> String:
	if not supper_contact(game): return ""
	var dinner := supper(game)
	if dinner.has("withdrawn") and not dinner.has("choice"): return ""
	if dinner.has("choice"):
		return "served" if game.apartment().night > int(dinner.decided) else "preparing"
	return "decision" if dinner.has("due") else "introduction"

static func choose_supper(game, choice: String) -> bool:
	if supper_stage(game) != "decision" or choice not in ["round","subscriptions","leave"]: return false
	var before: Dictionary = game.profile.duplicate(true)
	var dinner := supper(game)
	dinner.choice = choice
	dinner.decided = game.apartment().night
	if choice != "leave": game.award_relationship_stage(BEATRICE)
	return commit(game,before)

static func supper_result(choice: String) -> String:
	match choice:
		"round": return "Ida put a penny bowl beside the peg rail. I asked two fellows who never buy a round to get the spoons out. Both came and ate. One stayed to wash up. We’ll try it again next week."
		"subscriptions": return "We have enough put by to order barley on Friday. Dot took the subscriptions upstairs where nobody could see what a neighbour gave. I kept the sixth plate open for whoever came down late."
		_: return "I bought beans and fed four at the kitchen bench. The butcher can have his money on Friday. I still mean to make it a regular supper, but I won’t promise a fifth plate until I know what I can pay for."

static func beatrice_meeting_available(game) -> bool:
	var dinner := tea(game)
	if not enabled(game) or not dinner.has("date_night") or dinner.has("date"): return false
	if int(game.apartment().night) <= int(dinner.date_night) or not game.Week.open("cellar",game.apartment().night): return false
	return game.Household.eligible(game,BEATRICE) and game.relationship_value(BEATRICE) >= 10 and game.at_night_post(BEATRICE,"cellar") and game.NightRoster.busy(game,BEATRICE,"cellar").is_empty()

static func beatrice_date_stage(game) -> String:
	if not supper_contact(game) or game.Household.distant(game,BEATRICE): return ""
	var bond: Dictionary = game.Following.book(game).people.get(BEATRICE,{})
	if bond.get("beatrice_friend",false): return "friends"
	if bond.get("beatrice_tea",false):
		return "together" if game.Relationships.other_name(game,game.Relationships.current(game)) == BEATRICE else "parted"
	var dinner := tea(game)
	if dinner.get("date", "") == "friends": return "friends"
	if dinner.get("date", "") in ["together","withdrawn"]: return ""
	if dinner.has("date_night"): return "meeting" if beatrice_meeting_available(game) else "waiting"
	return "invite" if supper_stage(game) == "served" and game.Household.ready_for_romance(game,BEATRICE) else ""

static func beatrice_date(game, choice: String) -> bool:
	var stage := beatrice_date_stage(game)
	if stage != "meeting" and not (stage == "invite" and choice == "invite"): return false
	if stage == "meeting" and choice not in ["together","friends"]: return false
	var before: Dictionary = game.profile.duplicate(true)
	var night: int = game.apartment().night
	if choice == "invite": book(game).tea = {"date_night":night}
	else:
		tea(game).date = choice
		var who: Dictionary = game.Following.book(game).people.get_or_add(BEATRICE,{})
		if choice == "together":
			who.merge({"bond":"romance","met":night,"beatrice_tea":true},true)
			game.Household.remember(game.apartment().get_or_add("household",{}),BEATRICE,"dating",night)
		else:
			who.merge({"bond":"friend","met":night,"beatrice_friend":true},true)
			game.Household.remember(game.apartment().get_or_add("household",{}),BEATRICE,"friends",night)
	return commit(game,before)

static func supper_after_rest(game, night: int) -> void:
	var plot: Dictionary = game.Ninth.record(game)
	if not plot.get("public_titles",{}).has("cellar") or not game.patron_available(BEATRICE): return
	if not plot.has("cellar_supper") and game.EveningPost.paced(game):
		var home: Dictionary = game.apartment()
		if night <= int(home.first_title_post_night)+1: return
		if home.get("optional_delivery_night",-1) == night: return
		home.optional_delivery_night = night
	var dinner: Dictionary = plot.get_or_add("cellar_supper",{"due":night+4})
	if not dinner.has("choice") and night >= int(dinner.due):
		dinner.choice = "leave"
		dinner.decided = night-1
	if dinner.get("notified",false): return
	var post: Dictionary = game.apartment().mail
	var key: String = game.Ninth.edition_key(game,"cellar_supper_" + game.state.color)
	if dinner.has("choice"):
		if night <= int(dinner.decided): return
		post[key+"_served"] = ["Beatrice Pike · Supper is served",supper_result(dinner.choice) + " — Beatrice"]
		dinner.notified = true
	elif not dinner.get("announced",false):
		post[key] = ["Beatrice Pike · " + SUPPER,"I can feed a room once. I'd like to afford to do it twice. On an evening the Copper Cellar is open this week, come to Ida’s bar and ask for me. I’d like your opinion before I order from the butcher. — Beatrice"]
		dinner.announced = true

static func rested(game) -> void:
	if not enabled(game): return
	var plan := record(game,"bus")
	var night: int = game.apartment().night
	supper_after_rest(game,night)
	if plan.get("stage","") in ["asked","withdrawn"] and night >= int(plan.due):
		if game.patron_available(NELL): set_bus_result(game,"alone")
		else: book(game).bus = {"stage":"closed"}
	elif plan.is_empty() and game.patron_available(NELL):
		var met: int = 0
		if game.opening_contact() == "Kit":
			met = game.apartment().get("conversation_visits",{}).get(NELL,{}).get("first_night",0)
		elif game.circuit_file().get("films",{}).has("ninth_opening"):
			met = 1
		if met > 0 and night >= met+3:
			set_bus_result(game,"alone")
	var pier := record(game,"pier")
	if pier.get("stage","") == "invited" and night > int(pier.night):
		pier.stage = "missed"

static func may_invite(game) -> bool:
	return contact(game,NELL) and game.Household.eligible(game,NELL) and game.relationship_value(NELL) >= 7 and game.Household.weekly_familiar(game,NELL) and record(game,"pier").is_empty()

static func invite(game) -> bool:
	if not may_invite(game): return false
	return reserve_pier(game,false)

static func can_make_pier_amends(game) -> bool:
	var prior := record(game,"pier")
	return prior.get("stage","") == "missed" and not prior.get("rescheduled",false) and contact(game,NELL) and game.Household.eligible(game,NELL) and game.relationship_value(NELL) >= 7

static func make_pier_amends(game) -> bool:
	if not can_make_pier_amends(game): return false
	return reserve_pier(game,true)

static func reserve_pier(game, rescheduled: bool) -> bool:
	var before: Dictionary = game.profile.duplicate(true)
	var today: int = game.apartment().night
	for night in range(today+1,today+8):
		if game.Week.weekday(night) == 6:
			book(game).pier = {"stage":"invited","night":night,"rescheduled":rescheduled}
			break
	return commit(game,before)

static func has_pier_appointment(game) -> bool:
	var meeting := record(game,"pier")
	if not enabled(game) or meeting.get("stage","") != "invited" or not game.Household.eligible(game,NELL): return false
	var night: int = game.apartment().night
	return night == int(meeting.night)

static func at_pier(game) -> bool:
	return has_pier_appointment(game) and game.at_night_post(NELL,"pier")

static func pier_romance_available(game) -> bool:
	return game.relationship_value(NELL) >= 7

static func settle_pier(game, choice: String) -> bool:
	if not at_pier(game) or choice not in ["date","friend"]: return false
	if choice == "date" and not pier_romance_available(game): return false
	var before: Dictionary = game.profile.duplicate(true)
	game.NightRoster.see(game,NELL,"pier")
	book(game).pier = {"stage":choice,"night":game.apartment().night}
	var who: Dictionary = game.Following.book(game).people.get_or_add(NELL,{})
	who.bond = "romance" if choice == "date" else "friend"
	who.met = game.apartment().night
	game.Household.remember(game.apartment().get_or_add("household",{}),NELL,"dating" if choice == "date" else "friends",game.apartment().night)
	if choice == "date": game.record_daily_relationship(NELL,1)
	return commit(game,before)

static func courtship(game) -> String:
	if game.Household.distant(game,NELL): return ""
	match record(game,"pier").get("stage",""):
		"date":
			if game.Relationships.other_name(game,game.Relationships.current(game)) != NELL:
				return "I’ve been back to the pier by myself. We can be civil in here. I’d like to keep that bench for walking on my own."
			if game.relationship_value(NELL) <= 4:
				return "I remember what you said on the pier. I also remember what you said to me last time. I’m going home on my own tonight. If you still mean what you said before, tell me when we’re both calm."
			return "I went past our bench. Somebody's scratched two names in it that aren’t ours. I like that we can still go down there and nobody knows what we said."
		"friend": return "I meant what I said down at the pier. I’ll save you half a flask, and you can still tell me when you think I’ve played an eight badly."
		"missed": return "I took a walk down to the water. The tide was right up against the steps by the time I left. I’m not keeping another evening free unless we talk about it first."
	return ""

static func beatrice_tea_reply(game) -> String:
	var bond: Dictionary = game.Following.book(game).people.get(BEATRICE,{})
	if bond.get("met",-1) == game.apartment().night:
		return "Yes. Let’s try the place by the bridge. The fish’s usually good and they’ve never once asked for my bread recipe. You can hold my hand on the way back if you like."
	if game.Household.evening_request(game,BEATRICE).get("status","") == "kept":
		return "The woman by the bridge asked if we wanted the same table again. I told her one chair was no use. I like it there with you."
	if game.Household.resident(game) == BEATRICE:
		return "Let me finish the count here. I’ll see you at ours. I’d like one meal this week where we don’t have to clear the table for cards."
	return "I’m still looking forward to supper by the bridge. Pick an evening when neither of us has to be here. I’m happy to keep the whole evening free."

static func staff_date_memory(game,actor: String) -> String:
	if not enabled(game) or actor not in [IDA,DOT] or game.Household.distant(game,actor): return ""
	var bond: Dictionary = game.Following.book(game).people.get(actor,{})
	if game.apartment().night <= bond.get("met",-1): return ""
	var choice: Dictionary = game.Household.social_attempt(game,actor)
	if choice.get("friends",false) and not choice.has("date_kept"):
		return "I put a clean copy of the programme aside for you. There’s a singer in next week you might like. We can each buy our own seat." if actor == IDA else "I did that sum after we split the chips. I’ve got the hand in my apron pocket. I’m going to see if I can catch Ida out with it."
	if not choice.has("date_kept"): return ""
	if game.Household.resident(game) == actor:
		return "I hung the theatre tickets on one of our coat hooks. Leave them there till I’ve copied the tune into my notebook, would you?" if actor == IDA else "If you’re coming up our stairs before me, leave the hall lamp on. I’ll bring the chips home this time. You can save me a little vinegar."
	if game.Relationships.other_name(game,game.Relationships.current(game)) == actor:
		return "There’s another operetta coming through. I’ll buy my ticket this time if you buy yours. I’d like to see you off duty again." if actor == IDA else "I saved you the corner at the chip shop. Don’t go buying me dinner every night, mind. I’ll tell you when I’d like company."
	return "I’m glad we talked. Tonight I’m just seeing to the room. What can I get you?" if actor == IDA else "I still take that way home. It’s a good walk on my own for the time being."

static func hettie_date_memory(game) -> String:
	if not enabled(game) or game.Household.distant(game,HETTIE): return ""
	var person: Dictionary = game.Following.book(game).people.get(HETTIE,{})
	if int(person.get("met",-1)) >= int(game.apartment().night): return ""
	var earlier: Dictionary = game.Household.social_attempt(game,HETTIE)
	if game.Relationships.other_name(game,game.Relationships.current(game)) == HETTIE:
		return "I got your address right when I wrote it out again. Elsie offered to check it. I told her this one was for me."
	if earlier.has("date_kept"):
		return "I still walk round by the washhouse. If you come with me sometime, we needn’t talk about who used to walk there. We can talk about the cards."
	if earlier.get("friends",false):
		return "I put your seven next to Elsie’s on the slate. She says mine is the only one she can read. Come and help me settle it some evening."
	return ""

static func bell_stake_reply(game) -> String:
	if not enabled(game) or game.venue().id != "cellar" or game.Household.distant(game,"Osric Bell"): return ""
	var stake: Dictionary = game.circuit_file().get("first_stake",{})
	if stake.get("backer","") != "bell" or not stake.get("paid",false): return ""
	return "The cashier brought your half of the slip round. I crossed the sum out in my book. If I offer you a cup of tea now, you needn’t look to see what I’ve written underneath."

static func rail_notice(game) -> String:
	match record(game,"bus").get("choice",""):
		"count": return "There’s a late bus trial on the depot board. The old laundry stop’s marked in chalk so they can move it again if they have to."
		"lift": return "Ida sent word about the lifts in her brother’s van. I put the note where the laundry girls can read it without asking at the counter."
		"alone": return "Nell asked me to make sure the night crew knows the bus will wait at the market on Saturdays. I’ll tell the women in person."
	return ""

static func commit(game, before: Dictionary) -> bool:
	if game.save() == OK: return true
	game.profile = before
	game.capture_snapshot()
	return false

static func journal(game) -> Array:
	var notes := []
	var bus := record(game,"bus")
	match bus.get("stage",""):
		"asked":
			var dates := bus_visit_dates(game)
			var lead := "Find her at the Copper Cellar on %s. After that she’ll go to the depot on her own." % dates
			if dates.is_empty(): lead = "The Cellar is closed until after her deadline. Nell will speak to the depot herself."
			notes.append(["cellar_bus",BUS,"Nell · Copper Cellar","Nell wants the last bus to stop by the laundry again. She asked you to help show the depot how many people need it. " + lead])
		"settled": notes.append(["cellar_bus",BUS,"Nell · From the depot",bus_outcome(bus.choice)])
		"closed": notes.append(["cellar_bus",BUS,"Copper Cellar","The depot meeting has passed. Nell couldn’t go."])
	var stool := record(game,"stool")
	if stool.get("stage","") == "asked": notes.append(["cellar_stool",STOOL,"Dot Pike · Copper Cellar","Dot wants a turn at the scorer’s stool. " + stool_lead(game)])
	if stool.has("choice"): notes.append(["cellar_stool",STOOL,"Dot and Beatrice Pike · Copper Cellar",stool_outcome(stool.choice)])
	var fellowship := record(game,"fellowship")
	if fellowship.has("choice") and game.apartment().night > int(fellowship.night):
		notes.append(["cellar_fellowship",FELLOWSHIP,"Hettie Pike · Harbour Fellowship",fellowship_outcome(fellowship.choice)])
	var dinner := supper(game)
	if dinner.has("choice") and game.apartment().night > int(dinner.decided):
		notes.append(["cellar_supper",SUPPER,"Beatrice Pike · Copper Cellar",supper_result(dinner.choice)])
	elif dinner.has("due") and not dinner.has("choice") and (dinner.get("discussed",false) or game.apartment().read.has(game.Ninth.edition_key(game,"cellar_supper_"+game.state.color)) or game.circuit_file().get("journal_read",{}).has("cellar_supper")):
		var last_day := WorldHistory.date_for_night(int(dinner.due)-1,false)
		notes.append(["cellar_supper",SUPPER,"Beatrice Pike · Copper Cellar","Beatrice is trying to pay for a regular supper at the Cellar. Ask Ida for Beatrice by %s on a night the Cellar is open. She has to decide what she can afford before she orders the food." % last_day])
	var appointment := tea(game)
	if appointment.has("date_night") and not appointment.has("date") and game.Household.eligible(game,BEATRICE):
		var lead := "On a later evening when the Cellar is open, ask for her at Ida’s bar and bring a story that isn’t about a match."
		if game.relationship_value(BEATRICE) < 10:
			lead = "Give her a little time. Catch up with her at Ida’s bar before asking if the invitation still stands."
		notes.append(["cellar_tea","Tea after closing","Beatrice Pike · Copper Cellar","Beatrice offered to meet upstairs away from the kitchen. " + lead])
	var pier := record(game,"pier")
	if pier.get("stage","") == "invited":
		notes.append(["nell_pier","A walk to Sunset Pier","Nell · Copper Cellar","Meet Nell by the rail at Sunset Pier on the evening of Sunday %s. The Cellar is closed that evening." % WorldHistory.date_for_night(pier.night,false)])
	return notes

static func rest_warnings(game) -> Array[String]:
	var lines: Array[String] = []
	if not enabled(game): return lines
	var night: int = game.apartment().night
	var dinner := supper(game)
	if not dinner.has("withdrawn") and dinner.has("due") and not dinner.has("choice") and night+1 >= int(dinner.due):
		if game.Week.open("cellar",night) and game.at_night_post(BEATRICE,"cellar"):
			lines.append(SUPPER+" · Beatrice orders the food tomorrow. You can still speak to her at Ida’s bar tonight.")
	var bus := record(game,"bus")
	if bus.get("stage","") == "asked":
		var future_open := false
		for following in range(night+1,int(bus.due)):
			if game.Week.open("cellar",following): future_open = true
		if not future_open and game.Week.open("cellar",night) and game.at_night_post(NELL,"cellar"):
			lines.append(BUS+" · Tonight is your last chance to help before Nell goes to the depot.")
	var pier := record(game,"pier")
	if pier.get("stage","") == "invited" and night == int(pier.night) and at_pier(game):
		lines.append("A walk to Sunset Pier · Nell is waiting at the rail this evening.")
	return lines
