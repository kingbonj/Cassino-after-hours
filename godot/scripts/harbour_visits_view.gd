extends RefCounted

const DialogueTopics = preload("res://scripts/dialogue_topics.gd")
const Town = preload("res://scripts/harbour_visits.gd")
const Indicators = preload("res://scripts/quest_indicators.gd")
const MapActivities = preload("res://scripts/map_activities.gd")
const Week = preload("res://scripts/harbour_week.gd")
const WardCase = preload("res://scripts/ward_investigation.gd")
const ClockCase = preload("res://scripts/clock_investigation.gd")
const WorldHistory = preload("res://scripts/world_history.gd")
const HouseholdDialogue = preload("res://scripts/household_dialogue.gd")

static func directory(home) -> void:
	home.map(0)

static func travel(home,id: String) -> void:
	if not Town.can_visit(home.game,id): return
	home.walk(true,visit.bind(home,id),Town.route(id))

static func visit(home,id: String, message := "") -> void:
	var game = home.game
	if not Town.can_visit(game,id):
		directory(home)
		return
	var s: Dictionary = Town.site(home.game,id)
	var inside := Town.open(game,id)
	var staffed := Town.host_present(game,id)
	var busy := Town.host_busy(game,id)
	if staffed and game.NightRoster.see(game,s.actor,"town_"+id): game.persist_profile()
	home.canvas("home_town_visit",load(Town.art(id)))
	home.front.ui.set_meta("visiting_site",id)
	home.front.ui.set_meta("explore_location",true)
	var leave: Callable = home.open_travel_map.bind(Town.route(id),false,visit.bind(home,id))
	home.front.ui.set_meta("town_back",leave)
	home.front.block(Rect2(18,18,560,69),home.INK,home.GOLD)
	home.front.words(s.name,Rect2(32,24,534,34),24,home.GOLD)
	home.front.words("Visiting · "+Town.hours(id),Rect2(32,57,530,23),16,home.PAPER)
	home.front.action(preload("res://scripts/campaign_journal.gd").badge(game),Rect2(584,19,147,36),home.front.open_campaign_journal).tooltip_text="Review your leads and return here."
	home.front.action("WORLD MAP",Rect2(738,19,199,36),leave).tooltip_text="Leave this address and choose your next destination."
	var entry := Town.record(game,id)
	var line: String = s.scenes[posmod(int(game.apartment().night)+Town.week(game),s.scenes.size())]
	if id=="ward" and inside:
		line += " "+str(entry.get("last_hand","There’s a spare chair at the card table. The patients have their score pencils ready."))
	if id=="whaling" and game.Ninth.active(game):
		var shed: Dictionary = game.Ninth.shed_offer(game)
		if shed.get("stage","") in ["resolved","independent"]: line = shed.report
	if id=="whaling" and Week.wharf_record(game).has("resolved"): line += " M. Glass is on the crew board now."
	if not inside: line="Ward visiting hours are over. A shaded lamp still burns at the night dispensary."
	elif not staffed: line = Town.host_absence(game,id)
	if not message.is_empty(): line=message
	var has_second_row: bool = entry.get("stage",0)==3 or id=="ward"
	var shift := 0 if has_second_row else 61
	var text_height := clampf(home.front.FONT.get_multiline_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,877,19).y+8,34,88)
	var panel_y := 430+shift-text_height
	home.front.block(Rect2(18,panel_y,924,558-panel_y),home.INK,home.GOLD)
	home.front.words(line,Rect2(34,panel_y+4,888,text_height),19,home.PAPER)
	if inside:
		if staffed:
			var notice := {}
			if busy.is_empty() and not game.Social.refuses(game,s.actor):
				var stage: int = entry.get("stage",0)
				if id == "reading" and ClockCase.can_report(game) and ClockCase.at_reading_room(game):
					notice = {"symbol":"?","colour":Indicators.OPTIONAL,"tip":ClockCase.TITLE}
				elif stage in [0,2]:
					notice = {"symbol":"?" if stage == 2 else "!","colour":Indicators.OPTIONAL,"tip":s.title}
				elif id == "reading" and ClockCase.can_open(game):
					notice = {"symbol":"!","colour":Indicators.OPTIONAL,"tip":ClockCase.TITLE}
				elif follow_up_available(game,id):
					notice = {"symbol":"?" if id == "ward" and WardCase.action(game) == WardCase.REPORT else "!","colour":Indicators.OPTIONAL,"tip":"Follow up with "+s.actor}
				elif Town.weekly_available(game,id):
					notice = {"symbol":"!","colour":Indicators.REPEATABLE,"tip":"Weekly scorecard"}
			home.people_here("ON DUTY",[[s.actor,talk.bind(home,id),busy,notice]],Vector2(23,108))
		if entry.get("stage",0)==3 and staffed:
			var weekly: Button=home.front.action("Weekly scorecard",Rect2(324,439+shift,277,43),practice.bind(home,id))
			weekly.disabled=not Town.weekly_available(game,id)
			weekly.tooltip_text="Return after feeding." if game.fatigued() else "Repeatable · Earn %d credits. A new hand each Monday." % game.credit_reward(2) if not weekly.disabled else "Fee collected. A fresh hand arrives on Monday."
		var errands := pending(game,id)
		if not errands.is_empty():
			var task: Button=home.front.action("Follow a lead (%d)"%errands.size(),Rect2(615,439+shift,304,43),leads.bind(home,id))
			task.tooltip_text="Inspect the evidence you came to find."
	if id == "ward" and WardCase.records_available(game):
		var copies: Button = home.front.action(WardCase.REGISTER,Rect2(174,131,234,38),ward_register.bind(home))
		copies.tooltip_text = "The admissions clerk left these copies beside the visitors’ book for you."
	if inside and id=="ward":
		var bedside: Button=home.front.action("Play bedside Cassino",Rect2(34,502,279,43),play_local.bind(home,id))
		bedside.disabled=not Town.table_available(game,id)
		bedside.tooltip_text="Play a friendly deal with %s. The patients record the result. No stakes." % s.actor
		if bedside.disabled: bedside.tooltip_text="Return after feeding." if game.fatigued() else "Finish your current commitment before joining the ward table."
		if not staffed: bedside.tooltip_text = Town.host_absence(game,id)
		elif game.Social.refuses(game,s.actor): bedside.tooltip_text = "%s doesn’t want a game with you tonight." % s.actor
	if staffed and busy.is_empty() and entry.get("stage",0)==3:
		home.front.action(Town.SERVICES[id],Rect2(324 if id=="ward" else 34,502,277,40),service.bind(home,id)).tooltip_text=Town.keepsake_tip(game,id)
	if Town.dispensary_open(game,id):
		var status: String=game.Asylum.feed_status(game)
		var feed: Button=home.front.action("Visit night dispensary",Rect2(615,502,304,43),dispense.bind(home))
		feed.disabled=not game.Asylum.can_feed(game)
		feed.tooltip_text=status
		if not inside and not feed.disabled: feed.grab_focus()
		if not inside and status!=message: home.front.words(status,Rect2(34,493,558,61),16,home.PAPER)
	if inside and staffed and busy.is_empty() and follow_up_available(game,id):
		home.front.action("FOLLOW UP WITH "+s.actor.to_upper(),Rect2(600,63,337,37),ninth_visit.bind(home,id))
	elif id == "tesla" and inside and staffed and busy.is_empty() and game.Ninth.active(game):
		var plot: Dictionary = game.Ninth.record(game)
		if plot.has("receiver_heard") and not plot.has("receiver_returned") and not plot.has("receiver_withdrawn") and not game.Social.refuses(game,s.actor) and not game.Household.distant(game,s.actor):
			home.front.action("COMPARE THE BULLETIN",Rect2(600,63,337,37),func():
				var previous: Dictionary = game.profile.duplicate(true)
				plot.receiver_returned = true
				var sent: bool = game.Ninth.Knowledge.queue(game,"town/future_signal",s.actor,"Sylvia Crane","private copy")
				if home.commit():
					var reply := "Tesla lays your figures beside the roll. Eight to three on both. He dates the sheets."
					reply += " He addresses a copy to Sylvia. “I’d like to borrow her clock.”" if sent else " He folds them together and puts them in the drawer."
					visit(home,id,reply)
				else:
					game.profile = previous
					game.capture_snapshot()
					visit(home,id,home.notice))
	elif id == "light" and busy.is_empty() and game.Tide.can_read_light_log(game):
		home.front.action("READ THE WATCH LOG WITH "+s.actor.get_slice(" ",0).to_upper(),Rect2(551,63,386,37),light_log.bind(home))

static func light_log(home) -> void:
	var game = home.game
	var previous: Dictionary = game.profile.duplicate(true)
	if not game.Tide.read_light_log(game):
		visit(home,"light")
		return
	if not home.commit():
		game.profile = previous
		game.capture_snapshot()
		visit(home,"light",home.notice)
		return
	var choice: int = game.Ninth.record(game).town.light
	var first := "I know those oars. My boy wintered them in my shed. No one stows both if they’re in trouble under way." if choice == 0 else "I read your warning to two boats on the way out. One turned round. The other skipper made me put it in writing for his crew."
	var comparison := "Six years ago the watch took the same bearing from this window. They wrote ‘Keeper’s Stair’ beside it. That stair is under the quay. There’s no way a lamp down there could shine out here. The Host at the House Without Address keeps the old stair key. Here, take a copy."
	var witness := Town.host(game,"light")
	if witness == "Min Shaw":
		first = "The search party counted both oars. I asked twice before I wrote that down." if choice == 0 else "I took your warning to the boats myself. One skipper came back for the bearing in writing."
		comparison = "Look at the dates, Silas. Six years apart, same bearing, taken from this window. The first watch wrote ‘Keeper’s Stair’ in the margin. But the stair’s under the quay. I’ve copied both entries for you. The Host at the House Without Address has the key."
	home.conversation("town_ninth",witness,"The old bearing",load(Town.art("light")))
	home.front.ui.set_meta("town_back",visit.bind(home,"light"))
	home.text_page([first,comparison],Rect2(391,142,512,275))
	home.front.action("BACK TO WIDOW’S LIGHT",Rect2(391,466,326,40),visit.bind(home,"light")).grab_focus()

static func follow_up_available(game, id: String) -> bool:
	if not game.Ninth.town_event_available(game,id): return false
	return id != "ward" or WardCase.record(game).is_empty() or not WardCase.action(game).is_empty()

static func ninth_visit(home,id: String,from_talk := false) -> void:
	var game = home.game
	if not game.Ninth.town_event_available(game,id) or not Town.host_busy(game,id).is_empty():
		visit(home,id)
		return
	var scene: Array = game.Ninth.town_scene(game,id)
	var actor := Town.host(game,id)
	var back: Callable = talk.bind(home,id) if from_talk else visit.bind(home,id)
	if id == "ward":
		var plot: Dictionary = game.Ninth.record(game)
		if not plot.has("ward_visit"):
			var previous: Dictionary = game.profile.duplicate(true)
			plot.ward_visit = game.apartment().night
			WardCase.begin(game,actor)
			game.Ninth.Knowledge.receive(game,"palace/harrow_wife",actor,"local visit","player","firsthand")
			if not home.commit():
				game.profile = previous
				game.capture_snapshot()
				visit(home,id,home.notice)
				return
	if id == "ward" and not WardCase.record(game).is_empty() and game.apartment().night > game.Ninth.record(game).ward_visit:
		ward_conversation(home,actor,back)
		return
	home.conversation("town_ninth",actor,Town.sites[id].name,load(Town.art(id)))
	home.front.ui.set_meta("town_back",back)
	if id == "whaling":
		draw_shed(home)
		return
	var introduction: String = scene[0]
	if id == "ward":
		if game.apartment().night <= game.Ninth.record(game).ward_visit:
			home.text_page([introduction + " The patient taps the empty chair. “Come back on the nurse’s next shift, will you? I want a night to think before anyone does anything in my name.”"],Rect2(391,150,512,245))
			home.front.action("BACK",Rect2(391,456,115,35),back)
			return
		introduction = "The patient has kept the chair beside the bed for you. “I want this on record. If the board won’t hear me straight away, I’d sooner change wards.” %s has brought a complaint form and checked which beds are free." % actor
	home.text_page([introduction],Rect2(391,150,512,177))
	for choice in 2:
		var answer: Button = home.front.action(scene[choice+1],Rect2(391,344+choice*48,512,42),func():
			var previous: Dictionary = game.profile.duplicate(true)
			if not game.Ninth.settle_town_event(game,id,choice):
				visit(home,id)
				return
			if home.commit():
				visit(home,id,scene[choice+3])
			else:
				game.profile = previous
				game.capture_snapshot()
				ninth_visit(home,id,from_talk))
		if id in ["ward","tesla","hotel","cinema"]: Indicators.decision(answer)
	home.front.action("BACK",Rect2(391,456,115,35),back)

static func ward_conversation(home, actor: String, back: Callable, reply := "") -> void:
	var game = home.game
	home.conversation("town_ninth",actor,WardCase.TITLE,load(Town.art("ward")))
	home.front.ui.set_meta("town_back",back)
	var next := WardCase.action(game)
	var speech := reply
	if speech.is_empty():
		if next == WardCase.INTERVIEW:
			speech = "The patient has kept the chair beside the bed for you. “Before you write anything down, ask me when I said I wanted the visits to stop. That's the part nobody seems to have kept.”"
		elif next == WardCase.REPORT:
			speech = "The nurse makes room for the admissions copies. “If you want to give the board an account, the patient’s waiting to hear what you think the dates tell us. Moving to the other ward doesn't require the board's permission.”"
		else:
			speech = WardCase.objective(game)
	home.text_page(speech.split("\n\n"),Rect2(391,145,512,173))
	var rows: VBoxContainer = home.conversation_choices(Rect2(390,324,512,126))
	if next == WardCase.INTERVIEW:
		home.conversation_reply(rows,WardCase.INTERVIEW,ward_exchange.bind(home,actor,back,"interview"))
	if next == WardCase.REPORT:
		home.conversation_reply(rows,WardCase.REPORT,ward_report.bind(home,actor,back,[] as Array[String]))
		if WardCase.confrontation_available(game):
			home.conversation_reply(rows,WardCase.CONFRONT,ward_exchange.bind(home,actor,back,"confront"))
		elif WardCase.response_available(game):
			home.conversation_reply(rows,"Read Harrow’s signed reply",ward_exchange.bind(home,actor,back,"response"))
	home.front.action("BACK",Rect2(391,466,115,35),back).grab_focus()

static func ward_exchange(home, actor: String, back: Callable, step: String) -> void:
	var reply := WardCase.exchange(home.game,step)
	if reply.is_empty(): reply = "This account could not be filed. Please try again when the ward is ready."
	elif step == "interview": reply = WardCase.PATIENT+"\n\n"+reply
	ward_conversation(home,actor,back,reply)

static func ward_register(home) -> void:
	var account := WardCase.exchange(home.game,"register")
	home.folio("ward_admissions","Ward Seven · Admissions copies",load(Town.art("ward")))
	home.front.ui.set_meta("town_back",visit.bind(home,"ward"))
	var copy := "The admissions copies could not be filed. Return to the ward and try again." if account.is_empty() else account
	home.text_page([copy],Rect2(126,157,700,220))
	home.front.action("BACK TO WARD SEVEN",Rect2(126,458,230,40),visit.bind(home,"ward")).grab_focus()

static func ward_report(home, actor: String, back: Callable, answers: Array[String]) -> void:
	if WardCase.action(home.game) != WardCase.REPORT:
		ward_conversation(home,actor,back)
		return
	home.conversation("town_ninth",actor,WardCase.TITLE,load(Town.art("ward")))
	home.front.ui.set_meta("town_back",ward_conversation.bind(home,actor,back))
	var step := answers.size()
	var filing := step == WardCase.QUESTIONS.size()
	var prompt: String = WardCase.QUESTIONS[step][0] if not filing else "You read back your account. “"+WardCase.findings_text(answers)+"” The patient will consent to a complaint or a transfer. They ask that the other ward only receives the records it needs for their care."
	var choices: Array = WardCase.DISPOSITIONS if filing else WardCase.QUESTIONS[step][1]
	home.text_page([prompt],Rect2(391,145,512,134))
	var rows: VBoxContainer = home.conversation_choices(Rect2(390,293,512,164))
	for index in choices.size():
		var label: String = choices[index] if filing else choices[index][1]
		var answer: Button = home.conversation_reply(rows,label,func():
			if not filing:
				var next := answers.duplicate()
				next.append(choices[index][0])
				ward_report(home,actor,back,next)
				return
			var outcome := WardCase.submit(home.game,answers,index)
			if outcome.is_empty():
				ward_conversation(home,actor,back,"The account could not be filed. You can try again from here.")
				return
			var reward: int = WardCase.record(home.game).reward
			ward_conversation(home,actor,visit.bind(home,"ward"),outcome + (" You receive %d credits for facts checked against the ward records." % reward if reward > 0 else "")))
		if filing: Indicators.decision(answer)
	home.front.action("CANCEL REPORT",Rect2(391,470,225,35),ward_conversation.bind(home,actor,back)).grab_focus()

static func draw_shed(home) -> void:
	var game = home.game
	var scene: Array = game.Ninth.TOWN_SCENES.whaling
	var previous: Dictionary = game.profile.duplicate(true)
	if game.Ninth.hear_shed_offer(game) and not home.commit():
		game.profile = previous
		game.capture_snapshot()
		visit(home,"whaling","May’s request could not be saved. Try again.")
		return
	var quest: Dictionary = game.Ninth.shed_offer(game)
	var body: String = scene[0]
	var rows: VBoxContainer = home.conversation_choices(Rect2(390,324,510,165))
	if quest.stage in ["heard","declined"]:
		body += " I can give them until night %d. After that they’re moving their work to the quay." % quest.deadline
		if game.Ninth.next_shed_visit(game,game.apartment().night) != 0:
			home.conversation_reply(rows,"Leave the key with me until both crews can talk.",answer_shed.bind(home,true)).grab_focus()
		else:
			body = "The crews won’t be back together before the deadline. I’ll speak to them myself when they pick up the frames."
		if quest.stage == "heard":
			home.conversation_reply(rows,"You should make the decision, May.",answer_shed.bind(home,false))
	elif game.apartment().night < quest.due:
		body = "The net crew are marking out how far their frames reach. Come by tomorrow, if we’re open. I’d like you to see the marks before we move anything."
	else:
		body = "They left room for the old crew’s list. One of the net frames still takes up half the doorway. If we share, I’ll make them move it every evening. If we keep the shed for meetings, they’ll mend outdoors."
		for index in 2:
			var answer: Button = home.conversation_reply(rows,scene[index+1],finish_shed.bind(home,index))
			Indicators.decision(answer)
	home.text_page([body],Rect2(391,150,512,165))
	home.conversation_reply(rows,"Back to the station",visit.bind(home,"whaling"))

static func answer_shed(home, accepted: bool) -> void:
	var game = home.game
	var before: Dictionary = game.profile.duplicate(true)
	if not game.Ninth.answer_shed(game,accepted): return
	if home.commit():
		var reply := "May keeps both crews’ proposals on the board. Check your journal for the next visit." if accepted else "May agrees to settle it herself. If you change your mind, speak to her before the crews’ last joint visit."
		visit(home,"whaling",reply)
	else:
		game.profile = before
		game.capture_snapshot()
		visit(home,"whaling","May’s answer could not be saved. Try again.")

static func finish_shed(home, choice: int) -> void:
	var game = home.game
	var before: Dictionary = game.profile.duplicate(true)
	if not game.Ninth.settle_town_event(game,"whaling",choice): return
	if home.commit():
		visit(home,"whaling",game.Ninth.shed_lead(game))
	else:
		game.profile = before
		game.capture_snapshot()
		visit(home,"whaling","May’s answer could not be saved. Try again.")

static func dispense(home) -> void:
	if home.front.current!="home_town_visit" or home.front.ui.get_meta("visiting_site","")!="ward" or not Town.dispensary_open(home.game,"ward"): return
	if not home.game.Asylum.can_feed(home.game):
		visit(home,"ward",home.game.Asylum.feed_status(home.game))
		return
	var accepted: bool=home.game.Asylum.feed(home.game)
	visit(home,"ward","The porter draws the hatch across. You drink in private. Your strength returns. Your next campaign game starts with one extra Cassino point." if accepted else "The ration could not be recorded. Try the hatch again.")

static func pending(game,at: String) -> Array:
	return Town.sites.keys().filter(func(id): return Town.sites[id].target==at and Town.record(game,id).get("stage",0)==1)

static func leads(home,id: String) -> void:
	home.folio("town_leads",Town.sites[id].name,load(Town.art(id)))
	home.front.ui.set_meta("town_back",visit.bind(home,id))
	var y := 135
	for key: String in pending(home.game,id):
		var task: Button=home.front.action(Town.sites[key].field,Rect2(125,y,700,42),resolve_field.bind(home,key,id))
		task.disabled = not Town.field_available(home.game,key,id)
		var hold := Town.request_hold(home.game,key)
		task.tooltip_text = hold if not hold.is_empty() else Town.host_absence(home.game,id) if task.disabled else Town.sites[key].errand
		y+=55
	home.front.action("BACK",Rect2(125,475,170,36),visit.bind(home,id))

static func resolve_field(home,key: String,id: String) -> void:
	if Town.collect(home.game,key,id):
		visit(home,id,Town.FIELD_NOTES[key]+" Return to "+Town.host(home.game,key)+".")
	else: visit(home,id,"The ledger could not be updated. Please try again.")

static func clock_page(home, text: String) -> VBoxContainer:
	var actor := Town.host(home.game,"reading")
	home.conversation("reading_clock",actor,ClockCase.TITLE,load(Town.art("reading")))
	home.front.ui.set_meta("town_back",talk.bind(home,"reading"))
	home.text_page([text],Rect2(389,145,505,144),19,home.PAPER,true)
	var options: VBoxContainer = home.conversation_choices(Rect2(390,299,502,166))
	home.front.action("BACK TO CONVERSATION",Rect2(390,478,318,37),talk.bind(home,"reading")).grab_focus()
	return options

static func open_clock_case(home) -> void:
	if not ClockCase.can_open(home.game) or not ClockCase.at_reading_room(home.game):
		talk(home,"reading")
		return
	var options := clock_page(home,ClockCase.opening(home.game))
	home.conversation_reply(options,"I’ll check the records at the Night Mail.",func():
		if ClockCase.begin(home.game): talk(home,"reading")
		else: clock_page(home,"I couldn’t file the request. Ask me about it again."))

static func clock_findings(home, answers: Array) -> void:
	if not ClockCase.can_report(home.game) or not ClockCase.at_reading_room(home.game):
		talk(home,"reading")
		return
	if answers.size() < ClockCase.ASSESSMENT.size():
		var question: Array = ClockCase.ASSESSMENT[answers.size()]
		var options := clock_page(home,question[0])
		for index in question[1].size():
			home.conversation_reply(options,question[1][index],clock_findings.bind(home,answers+[index]))
		return
	var options := clock_page(home,"What do you want me to do with the papers? Once I send a copy out, we can’t call it back.")
	for choice: Array in ClockCase.FILINGS:
		var pick: Button = home.conversation_reply(options,choice[1],func():
			var outcome := ClockCase.submit(home.game,answers,choice[0])
			clock_page(home,outcome if not outcome.is_empty() else "I couldn’t file the account. The papers are still here."))
		Indicators.decision(pick)

static func talk(home,id: String,clarify := false) -> void:
	if not Town.host_present(home.game,id) or not Town.host_busy(home.game,id).is_empty():
		visit(home,id)
		return
	var s: Dictionary=Town.site(home.game,id)
	var entry := Town.record(home.game,id)
	var stage := int(entry.get("stage",0))
	var patient_case: bool = id == "ward" and follow_up_available(home.game,id)
	home.conversation("town_chat",s.actor,s.title,load(Town.art(id)))
	home.front.ui.set_meta("town_back",visit.bind(home,id))
	var replies: VBoxContainer = home.conversation_choices(Rect2(390,306,502,149))
	preload("res://scripts/challenge_offer.gd").add_to(replies,home.game,s.actor,home.play_home_challenge,false,id)
	if home.game.Social.refuses(home.game,s.actor):
		home.text_page([home.game.Social.refusal(home.game,s.actor)],Rect2(389,145,505,153),19,home.PAPER,true)
		home.front.action("BACK",Rect2(390,409,300,37),visit.bind(home,id)).grab_focus()
		return
	var lines := []
	match stage:
		-1: lines.append("We can leave that business there.")
		0:
			if entry.get("request","") == "declined":
				lines.append(Town.refusal(id))
			lines.append(s.errand if clarify else s.opening)
		1: lines.append(s.errand+" Come back when you’ve had a look.")
		2: lines.append(s.decision)
		3: lines.append(s.outcomes[int(entry.choice)])
	if patient_case:
		lines.append("There’s a patient who’s asked for company before Dr Harrow comes back. Have you a minute?" if WardCase.record(home.game).is_empty() else "Are you here to talk about the evening visitors?")
	if id == "reading" and ClockCase.can_open(home.game) and ClockCase.at_reading_room(home.game):
		lines.append("A couple of Night Mail porters brought me their pay envelopes. They wanted to know whether my watch had stopped.")
	home.text_page(lines,Rect2(389,145,505,153),19,home.PAPER,stage!=3)
	if id == "reading" and ClockCase.at_reading_room(home.game):
		if ClockCase.can_open(home.game):
			var invitation: Button = home.conversation_reply(replies,ClockCase.ASK_EDWIN,open_clock_case.bind(home))
			Indicators.quest(invitation,{"symbol":"!","colour":Indicators.OPTIONAL,"tip":ClockCase.TITLE})
		elif ClockCase.can_report(home.game):
			var report: Button = home.conversation_reply(replies,ClockCase.REPORT,clock_findings.bind(home,[]))
			Indicators.quest(report,{"symbol":"?","colour":Indicators.OPTIONAL,"tip":ClockCase.TITLE})
	if patient_case:
		home.conversation_reply(replies,"May I speak with the patient?" if WardCase.action(home.game) != WardCase.REPORT else "I’ve brought the admissions dates.",ninth_visit.bind(home,id,true))
	elif home.game.Ninth.town_event_available(home.game,id):
		var topic: String = {
			"whaling":"What do the crews want to do with the cutting shed?",
			"light":"Who went to look for the light?",
			"tesla":"What came through the receiver?",
			"cinema":"Can you show me the changed frame?",
			"reading":"What did the ships’ logbooks say?",
			"press":"May I see the three drawings?",
			"hotel":"Has the traveller been back?",
		}.get(id,"")
		if not topic.is_empty(): home.conversation_reply(replies,topic,ninth_visit.bind(home,id,true))
	elif id == "ward" and home.game.Ninth.active(home.game) and not home.game.Household.distant(home.game,s.actor):
		var plot: Dictionary = home.game.Ninth.record(home.game)
		var outcome: int = plot.get("town",{}).get("ward",-1)
		if outcome != -1 and home.game.relationship_value(s.actor) >= 6 and home.game.apartment().night > plot.get("ward_decision_night",0):
			var update := "The clerk brought the hearing date round in person. The patient asked me to sit beside them when they give their account." if outcome == 0 else "They asked for yesterday’s sports page. It’s the first thing they’ve asked me for in that bed. I’ll take it over after rounds."
			var investigation := WardCase.record(home.game)
			if investigation.has("outcome"): update = investigation.outcome
			home.conversation_reply(replies,"How is the patient getting on?",local_history.bind(home,id,update,talk.bind(home,id)))
	if stage==0:
		var reconsider: bool = entry.get("request","") == "declined"
		home.conversation_reply(replies,"I’ve reconsidered." if reconsider else "I’ll take a look.",accept.bind(home,id)).tooltip_text="Accept this request and open its journal thread."
		if not reconsider:
			home.conversation_reply(replies,"Decline for now",func():
				if Town.refuse(home.game,id): talk(home,id)
				else: visit(home,id,"The decision could not be saved. Try again."))
		if not clarify:
			var question := "What would I have to do?"
			var choose := DialogueTopics.open.bind(home.game,s.actor,question,s.errand,talk.bind(home,id,true))
			var enquiry := home.conversation_reply(replies,question,choose) as Button
			DialogueTopics.enquiry(enquiry,home.game,s.actor,s.errand)
	elif stage==2:
		for i in 2:
			var decision: Button = home.conversation_reply(replies,s.choices[i],decide.bind(home,id,i))
			decision.tooltip_text = "Give "+s.actor+" your answer."
	if stage != 2:
		var game: CassinoCampaign = home.game
		if game.Ninth.active(game):
			var history := WorldHistory.town_history(id)
			if not history.is_empty():
				var present := local_history.bind(home,id,history.reply,talk.bind(home,id,clarify))
				var choose := DialogueTopics.open.bind(game,s.actor,history.question,history.reply,present)
				var enquiry := home.conversation_reply(replies,history.question,choose) as Button
				DialogueTopics.enquiry(enquiry,game,s.actor,history.reply)
	var game: CassinoCampaign = home.game
	var back := talk.bind(home,id)
	var rumours := preload("res://scripts/rumours.gd")
	if rumours.available(game,s.actor):
		rumours.decorate(home.conversation_reply(replies,rumours.CAPTION,home.show_rumour.bind(s.actor,back,load(Town.art(id)))),game,s.actor)
	var topic := game.personal_conversation(s.actor,true)
	if not topic.is_empty():
		home.conversation_reply(replies,topic[0],social_talk.bind(home,id))
	var site := "town_"+id
	var recollection: Dictionary = game.Household.venue_date_recollection(game,s.actor,site)
	if not recollection.is_empty():
		home.conversation_reply(replies,recollection.topic,local_history.bind(home,id,recollection.line,back))
	if game.Household.can_flirt(game,s.actor) or game.Household.proposal_pending(game,s.actor) or game.Household.date_due(game,s.actor) or game.Household.friendship_available(game,s.actor,site):
		home.conversation_reply(replies,"A QUIET MOMENT",HouseholdDialogue.show.bind(home,s.actor,back,true,"quiet","",site))
	home.front.action("BACK",Rect2(390,465,300,37),visit.bind(home,id)).tooltip_text="Leave the conversation."

static func local_history(home,id: String,reply: String,back: Callable) -> void:
	var setting := Town.site(home.game,id)
	home.conversation("town_history",setting.actor,setting.name,load(Town.art(id)))
	home.front.ui.set_meta("town_back",back)
	home.text_page([reply],Rect2(389,145,505,235),19,home.PAPER,true)
	home.front.action("BACK",Rect2(390,465,300,37),back).grab_focus()

static func social_talk(home,id: String,reply := "") -> void:
	var game: CassinoCampaign = home.game
	if not Town.host_present(game,id) or not Town.host_busy(game,id).is_empty(): return
	var s: Dictionary = Town.site(game,id)
	var topic := game.personal_conversation(s.actor,true)
	if topic.is_empty() and reply.is_empty():
		talk(home,id)
		return
	home.conversation("town_social",s.actor,s.name,load(Town.art(id)))
	home.front.ui.set_meta("town_back",talk.bind(home,id))
	home.text_page([topic[1] if reply.is_empty() else reply],Rect2(389,145,505,140),19,home.PAPER,true)
	if reply.is_empty():
		var replies: VBoxContainer = home.conversation_choices(Rect2(390,293,502,155))
		for i in topic[2].size():
			home.conversation_reply(replies,topic[2][i][0],func():
				var answer := game.answer_personal_conversation(s.actor,topic[0],i,true)
				social_talk(home,id,answer if not answer.is_empty() else "The reply could not be saved."))
	home.front.action("BACK",Rect2(390,465,300,37),talk.bind(home,id)).grab_focus()

static func accept(home,id: String) -> void:
	if Town.start(home.game,id): visit(home,id,Town.objective(home.game,id))
	else: visit(home,id,"The ledger could not be updated. Please try again.")

static func decide(home,id: String,pick: int) -> void:
	if Town.settle(home.game,id,pick): visit(home,id,Town.objective(home.game,id))
	else: visit(home,id,"The ledger could not be updated. Please try again.")

static func practice(home,id: String,mask := 0,feedback := "") -> void:
	if not Town.weekly_available(home.game,id): visit(home,id); return
	var deal := Town.hand(home.game,id)
	home.conversation("town_score",Town.host(home.game,id),Town.sites[id].weekly,load(Town.art(id)))
	home.front.ui.set_meta("town_back",visit.bind(home,id))
	var prompt := "I play the %s. Mark the largest number of cards I can take in one capture. I’ll pay %d credits for a clean scorecard." % [Town.Rules.card_name(deal.played),home.game.credit_reward(2)]
	home.text_page([prompt,feedback] if feedback!="" else [prompt],Rect2(390,143,507,125),18,home.PAPER,true)
	for i in 4:
		var selected := (mask & (1<<i))!=0
		var b: Button=home.front.action(("✓ " if selected else "")+Town.Rules.label(deal.table[i]),Rect2(390+i*123,278,115,47),practice.bind(home,id,mask^(1<<i)))
		b.tooltip_text=("Unmark " if selected else "Mark ")+Town.Rules.card_name(deal.table[i])
		if selected: b.add_theme_color_override("font_color",home.GOLD)
	home.front.action("FILE SCORE",Rect2(390,347,242,40),submit.bind(home,id,mask)).tooltip_text="Check this capture against standard Cassino rules."
	home.front.action("PUT IT DOWN",Rect2(647,347,225,40),visit.bind(home,id)).tooltip_text="Leave this week’s scorecard for later."

static func submit(home,id: String,mask: int) -> void:
	var fee := Town.score(home.game,id,mask)
	if fee<0: visit(home,id,"The score could not be saved. You can file it again.")
	elif fee>0:
		visit(home,id,"Score filed · %d credits. Next card on Monday."%fee)
	else: practice(home,id,mask,"Mark a matching rank, or cards that add to it. If there’s a second matching group, you can take both together.")



static func service(home,id: String) -> void:
	var game=home.game
	if not Town.host_present(game,id) or Town.record(game,id).get("stage",0)!=3: return
	var s: Dictionary=Town.site(home.game,id)
	var lines := []
	var entry := Town.record(game,id)
	match id:
		"whaling","light":
			lines.append(entry.get("last_hand","Your name hasn’t been entered yet."))
			lines.append("Thursday after supper · May deals for the crew." if id=="whaling" else "Sunday after relief · "+Town.host(game,id)+" has time for a full deal.")
			lines.append("No stake. The first win each week pays %d credits. The result stays here in the book." % game.credit_reward(4))
		"ward":
			var ending: String=game.statements.record(game,"juno").get("ending","")
			var outcome: String = WardCase.record(game).get("outcome","")
			if not outcome.is_empty(): lines.append(outcome)
			elif ending.is_empty() and game.Ninth.active(game): lines.append("The porter takes the scores round. There’s a copy folded by the tea tray for the patients who didn’t watch the deal.")
			else: lines.append({"backed":"A postcard from Alf. ‘Walked to the pillar box myself.’ He’s asked for the scores by post.","exposed":"Alf’s sister collected his boots. The nurse folds the empty bedspread before she sits down with you.","sealed":"Alf was sent inland. There’s a second stamp on his envelope of scores in case it has to follow him."}.get(ending,"The porter takes the scores round. There’s a copy folded on the locker beside bed seven in case Alf wakes."))
			lines.append(game.apartment().get("public_score","The patients want to hear how your next public game goes."))
		"reading":
			lines.append("The league clerk keeps a page for each of your decks.")
			for colour in game.profile.colors:
				var run: Dictionary=game.profile.colors[colour]
				lines.append("%s circuit · %d venues cleared · Best score %d" % [game.color(colour).name,run.get("cleared",0),run.get("best",0)])
		"hotel":
			var level: int=game.frontier()
			var venue: Dictionary=game.venue_at(level)
			var closure: String=game.public_closure(venue.id)
			lines.append(s.actor+" opens the house directory at "+venue.name+". "+("Visiting nights: "+Week.hours(venue.id)+"." if closure.is_empty() else closure))
			var terms: Dictionary=game.entrance_quote(level)
			lines.append("Your name is on the register. You can go back without paying." if terms.admitted else "%s will vouch for you at the door." % terms.sponsor if terms.sponsor!="" else "The first table admits you free." if terms.due==0 else "They charge %d credits for first entry." % terms.due)
			lines.append("The desk blotter lists "+game.boss_at(level).name+" as the venue champion.")
		"press":
			lines.append(["The margin bears E.M.’s initials beside the borrowed line.","The girl’s verse has its own column, in a larger face than the weather report."][int(entry.choice)])
			lines.append(["‘The bell rang twice across the mud; the second note came home.’ Below it he has crossed out a whole paragraph about the echo.","The next proof carries a letter from a pilot. He used the bell to find the old channel before the buoy went in.","A blue pencil circles one word. ‘A bell cannot be lonely. Leave that to the man who hears it.’"][posmod(Town.week(game),3)])
		"tesla":
			lines.append("A lamp flashes with each mark." if entry.choice==0 else "The relay gives two beats for every registered mark.")
			lines.append("The test strip stops at "+str(game.progress(game.state.color).get("best",0))+", your best recorded public score. The apprentice has kept the strip to check the counter next week.")
		"cinema":
			lines.append(s.outcomes[int(entry.choice)])
			lines.append("Tonight’s results slide · "+str(game.apartment().get("public_score","The scorer has yet to send your first public result.")))
			if game.tailor_progress()>=9: lines.append("In the front row somebody mouths "+game.persona_name()+" before the name slide appears.")
		"wire":
			lines.append("The red lamp comes up. "+("Your voice" if entry.choice==0 else "The scorer")+" gives the corrected ruling.")
			lines.append("On the wire · "+str(game.apartment().get("public_score","The results clerk is waiting for the first signed score.")))
			var phase: int=game.Harbour.phase(game)
			if phase>=0: lines.append(game.Harbour.SEASON[phase])
	home.conversation("town_service",s.actor,Town.SERVICES[id],load(Town.art(id)))
	home.front.ui.set_meta("town_back",visit.bind(home,id))
	home.text_page(lines,Rect2(390,142,506,220),19,home.PAPER)
	if Town.table_available(game,id):
		home.front.action("PLAY A FULL DEAL",Rect2(390,374,293,40),play_local.bind(home,id)).tooltip_text="Play a friendly game here. Your campaign seat is held."
	home.front.action("BACK",Rect2(390,429,160,36),visit.bind(home,id)).tooltip_text="Return to the room."

static func play_local(home,id: String) -> void:
	if Town.sit(home.game,id): home.front.launch(home.game)
	else: visit(home,id,"The table could not be reserved.")
