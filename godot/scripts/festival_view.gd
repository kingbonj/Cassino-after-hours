extends RefCounted

const Festivals = preload("res://scripts/festivals.gd")
const Stage = preload("res://scripts/stage_layout.gd")
const Loot = preload("res://scripts/collectibles.gd")
const Items = preload("res://scripts/item_names.gd")
const HUD = preload("res://scripts/brass_hud.gd")
const StandingFigure = preload("res://scripts/standing_figure.gd")
const Challenge = preload("res://scripts/challenge_offer.gd")
const ScorePuzzle = preload("res://scripts/score_puzzle.gd")
const Story = preload("res://scripts/ladder_story.gd")
const StoryView = preload("res://scripts/ladder_story_view.gd")
const GOLD := Color("#edc279")
const PAPER := Color("#f5e6c8")

static func visit_status(game,id: String) -> String:
	return "Visit %s before winning the title at %s." % [Festivals.catalogue()[id].name,game.Ladder.festival_closing_venue(game,id).name]

static func travel(home, id: String, year: int) -> void:
	if not Festivals.open(home.game,id,year): return
	var event: Dictionary = Festivals.catalogue()[id]
	var route := {"site":id,"key":"festival_"+id,"name":event.name,"transport":"foot","music":"quayside",
		"approach":Festivals.backdrop(id,"arrival"),"interior":Festivals.backdrop(id,"interior"),
		"passage":event.travel,
		"camera":Vector2(-.16,.08),"fate":"","scenery_visit":true}
	home.walk(true,show.bind(home,id,year),route)

static func setting(home, id: String, year: int, back: Callable, leaving := false) -> Dictionary:
	var event: Dictionary = Festivals.catalogue()[id]
	home.canvas("home_festival",load(Festivals.backdrop(id,"interior")))
	var front = home.front
	front.ui.set_meta("explore_location",true)
	front.ui.set_meta("menu_back",back)
	HUD.plate(front.ui,Rect2(18,17,924,73))
	front.words(event.name,Rect2(36,23,680,34),27,GOLD)
	var subtitle: String
	if home.game.Ladder.active(home.game):
		subtitle = "Open until you win the title at %s" % home.game.Ladder.festival_closing_venue(home.game,id).name
	else:
		var today := Festivals.HISTORY.date_for_night(home.game.apartment().night)
		subtitle = "Tonight · %s   |   Programme · %s" % [today,Festivals.dates(id,year)]
	front.words(subtitle,Rect2(38,57,675,23),15,PAPER)
	front.action("APARTMENT" if leaving else "BACK",Rect2(777,26,139,38),back)
	return event

static func show(home, id: String, year: int, message := "") -> void:
	var ladder: bool = home.game.Ladder.active(home.game)
	if not Festivals.open(home.game,id,year):
		if ladder: home.room()
		else: home.map(0)
		return
	var back: Callable = home.room if ladder else home.map.bind(Festivals.catalogue()[id].name)
	if ladder and Festivals.visit(home.game,id,year) != OK and message.is_empty():
		message = "Couldn’t record this visit. Return to the festival to try again."
	if ladder and Story.active(home.game) and message.is_empty():
		var record := Festivals.part(home.game,id,year)
		if not record.get("story_arrival",false) and festival_story(home,id,year,"arrival",show.bind(home,id,year)): return
		if record.get("won",false) and not record.get("story_closing",false):
			if festival_story(home,id,year,"closing",show.bind(home,id,year),record.get("story_opponent","")): return
	var event := setting(home,id,year,back,ladder)
	var front = home.front
	var edition := Festivals.part(home.game,id,year)
	var visitor := Festivals.local_guest(home.game,id)
	if not ladder and not event.get("reserves",[]).is_empty():
		front.action("RESERVES",Rect2(530,33,118,38),reserves.bind(home,id,year))
	if not visitor.is_empty():
		front.action("VISITOR",Rect2(655,33,115,38),visitor_conversation.bind(home,id,year,visitor)).tooltip_text = "Speak to "+visitor+"."
	HUD.plate(front.ui,Rect2(79,109,802,435))
	var status := fixture_status(home.game,id,year,edition) if message.is_empty() else message
	if ladder:
		home.text_page([event.ladder_summary],Rect2(104,123,746,83),17,PAPER)
		front.words(status,Rect2(104,204,746,29),16,GOLD)
	else:
		home.text_page([event.summary,status],Rect2(104,130,746,103),17,PAPER)
	crew_tiles(home,id,year,Festivals.programme_cast(home.game,id),show.bind(home,id,year))
	var activity := midway.bind(home,id,year)
	if event.has("puzzles"): activity = puzzle.bind(home,id,year)
	elif event.has("drills"): activity = practise_valves.bind(home,id,year)
	elif event.has("lots"): activity = weigh_lot.bind(home,id,year)
	var spec := ScorePuzzle.entry_for(event.ladder_puzzle)
	if ladder:
		var copy := "REPLAY CASSINO PUZZLE" if home.game.profile.get("score_puzzles",{}).get(spec.id,{}).get("solved",false) else "PLAY CASSINO PUZZLE"
		front.action(copy,programme_action(0,0),cassino_puzzle.bind(home,id,year)).tooltip_text = spec.title+"\n"+ScorePuzzle.objective(spec)
		front.action("LOOK AROUND",programme_action(2,0),front.observe_scenery).tooltip_text = "Hide the programme. Click or press Escape to return."
	else:
		front.action(event.game.to_upper(),programme_action(0,0),activity)
		front.action("JOURNAL",programme_action(2,0),journal.bind(home,id,year))
	var watch_caption: String = "WATCH THE PROGRAMME" if ladder or event.watch.length() > 24 else event.watch.to_upper()
	front.action(watch_caption,programme_action(1,0),watch.bind(home,id,year)).tooltip_text = event.watch
	var today: int = home.game.apartment().night
	var booked := Festivals.booked(home.game,id,year,edition)
	var enrolling := Festivals.can_register(home.game,id,year,edition)
	var caption: String = event.signup.to_upper()
	if booked: caption = "RESUME FIXTURE" if edition.has("live") else "TAKE YOUR SEAT"
	if booked and ladder and int(edition.get("round",0)) > 0 and not edition.has("live"):
		caption = "PLAY NEXT ROUND"
	if edition.get("won",false): caption = "COMPETITION WON"
	elif not booked and edition.has("entrants"):
		caption = "ENTER AGAIN" if enrolling else "ENTRIES USED" if ladder else "ENTRY USED TONIGHT" if Festivals.next_entry_night(id,year,edition,today) > today else "RUN ENDED"
	elif not booked and not enrolling: caption = "ENTRIES CLOSED"
	var action: Button = front.action(caption,programme_action(0,1),seat.bind(home,id,year),HUD.ActionStyle.PRIMARY)
	action.disabled = (not ladder and today != Festivals.fixture_night(id,year,edition)) if booked else not enrolling
	action.tooltip_text = fixture_status(home.game,id,year,edition)
	front.action("COMPETITION RULES",programme_action(1,1),rules.bind(home,id,year))
	front.action("PRIZES",programme_action(2,1),prizes.bind(home,id,year))

static func programme_action(column: int, row: int) -> Rect2:
	return Rect2(103+256*column,422+56*row,242,42)

static func cassino_puzzle(home,id: String,year: int) -> void:
	var spec := ScorePuzzle.entry_for(Festivals.catalogue()[id].ladder_puzzle)
	if spec.is_empty() or not ScorePuzzle.ladder_offer(home.game,spec,id): return
	home.canvas("home_festival_puzzle",load(Festivals.backdrop(id,"interior")))
	home.front.present_puzzles(home.game,show.bind(home,id,year),spec,id)

static func reserves(home,id: String,year: int) -> void:
	var back := show.bind(home,id,year)
	var event := setting(home,id,year,back)
	HUD.plate(home.front.ui,Rect2(79,109,802,335))
	home.front.words("THE RESERVE PLAYERS",Rect2(104,136,746,35),25,GOLD)
	home.text_page(["Speak to the people who keep the programme running. They can also fill a seat at the competition."],Rect2(104,180,746,54),17,PAPER)
	crew_tiles(home,id,year,event.reserves,reserves.bind(home,id,year),true)

static func crew_tiles(home,id: String,year: int,people: Array,back: Callable,focus_first := false) -> void:
	var front = home.front
	var left := roundf((960.0-(people.size()*189.0-13.0))*.5)
	for index in people.size():
		var actor: Dictionary = people[index]
		var x := left+index*189.0
		var tile: Button = front.action(actor.name,Rect2(x,238,176,163),talk.bind(home,id,year,actor,back))
		tile.text = ""
		tile.accessibility_name = actor.name
		tile.set_meta("room_contact",true)
		tile.tooltip_text = actor.role
		front.picture(Festivals.portrait(id,actor.name),Rect2(x+38,241,100,100))
		front.words(actor.name,Rect2(x,345,176,30),16,PAPER,true).mouse_filter = Control.MOUSE_FILTER_IGNORE
		front.words(actor.role,Rect2(x+3,373,170,22),14,GOLD,true).mouse_filter = Control.MOUSE_FILTER_IGNORE
		if index == 0 and focus_first: tile.grab_focus()

static func fixture_status(game,id: String,year: int,edition: Dictionary) -> String:
	if game.Ladder.active(game):
		if edition.get("won",false): return "You won the competition. You can still enjoy the programme while the festival is open."
		if Festivals.booked(game,id,year,edition):
			return "You have a saved hand at the table." if edition.has("live") else "%s is ready." % Festivals.fixture_title(id,int(edition.get("round",0)))
		var entries := Festivals.entries_left(edition)
		var prefix := "The interrupted fixture was forfeited. " if edition.get("interrupted",false) else "Your run has ended. " if edition.get("out",false) else ""
		return prefix + ("Competition entries remaining · %d" % entries if entries else "You’ve used all your competition entries. The programme is still open.")
	if edition.get("won",false): return "You won the competition. The show continues through closing night."
	var today: int = game.apartment().night
	if not Festivals.has_booking(id,year,edition,today):
		var next := Festivals.next_entry_night(id,year,edition,today)
		if next == 0: return "There are no further entries this year. The programme is still open."
		if edition.has("entrants"):
			var result := "The interrupted fixture was forfeited." if edition.get("interrupted",false) else "Your run has ended." if edition.get("out",false) else "Your fixture has passed."
			if next == today: return result + " You can enter again tonight."
			return result + " Next entry " + Festivals.HISTORY.date_for_night(next) + "."
		return "First available entry · " + Festivals.HISTORY.date_for_night(next)
	var night := Festivals.fixture_night(id,year,edition)
	if edition.has("live"): return "You have a saved hand at the table."
	return "%s · %s" % [Festivals.fixture_title(id,int(edition.get("round",0))),Festivals.HISTORY.date_for_night(night)]

static func show_text(home, id: String, year: int, title: String, lines: Array, footer := false) -> void:
	setting(home,id,year,show.bind(home,id,year))
	HUD.plate(home.front.ui,Rect2(192,123,576,386))
	home.front.words(title,Rect2(221,145,517,45),25,GOLD)
	home.text_page(lines,Rect2(223,207,514,230 if footer else 275),19,PAPER)

static func conversation(home,id: String,year: int,actor: String,role: String,line: String,back: Callable) -> void:
	setting(home,id,year,back)
	var front = home.front
	var art: Texture2D = home.conversation_art.standing(actor)
	var artwork: Control
	if art:
		var figure := StandingFigure.new()
		figure.name = "StandingFigure"
		figure.floor_inset = 43.0
		front.ui.add_child(figure)
		figure.present(actor,art,25.0,243.0)
		artwork = figure
	else:
		var portrait := Festivals.portrait(id,actor)
		if portrait == null: portrait = home.conversation_art.texture(actor,"portrait")
		if portrait: artwork = front.picture(portrait,Rect2(35,213,235,235))
	var panel := HUD.plate(front.ui,Rect2(280,123,585,386))
	front.words(actor,Rect2(304,145,537,38),25,GOLD)
	front.words(role,Rect2(304,186,537,30),16,GOLD)
	home.text_page([line],Rect2(304,230,534,141),20,PAPER)
	if not home.game.Ladder.active(home.game) and home.game.private_games.can_ask(home.game,actor):
		preload("res://scripts/dialogue_actions.gd").install(panel,home.game,actor)
		var actions := panel.get_node("ConversationActions")
		var ask := Challenge.ask_button(home.game,actor)
		actions.add_child(ask)
		ask.pressed.connect(func():
			var reply := "I’m here for the festival tonight. If you fancy a game, the fixtures are in the programme."
			if role != "Visitor": reply = "I’m on duty here. You’ll find the Cassino fixtures in the programme."
			Challenge.present(front.ui,home.game,{"line":reply},Callable(),actor))
	panel.set_meta("speaker_caption",home.game.Ninth.display(home.game,actor))
	panel.set_meta("speaker",actor)
	panel.name = "DialogueBox"
	preload("res://scripts/dialogue_layout.gd").use_stage(panel,artwork,false,104.0)

static func talk(home,id: String,year: int,actor: Dictionary,back: Callable,subject := "") -> void:
	var edition := Festivals.part(home.game,id,year)
	var line: String = actor.lore
	var act: int = edition.get("act_seen",-1)
	match subject:
		"personal": line = actor.answer
		"act": line = actor.after if act == 1 else actor.closing
	var return_to_talk := talk.bind(home,id,year,actor,back)
	conversation(home,id,year,actor.name,actor.role,line,back)
	var front = home.front
	if subject.is_empty():
		front.action(actor.topic,Rect2(304,377,530,40),talk.bind(home,id,year,actor,back,"personal"))
		if act >= 1:
			var event: Dictionary = Festivals.catalogue()[id]
			var question: String = event.act_prompt if act == 1 else event.closing_prompt
			front.action(question,Rect2(304,430,530,40),talk.bind(home,id,year,actor,back,"act"))
		var met: Dictionary = edition.get_or_add("met",{})
		if not met.has(actor.name):
			met[actor.name] = home.game.apartment().night
			home.commit()
	else:
		front.action("BACK TO CONVERSATION",Rect2(304,377,530,40),return_to_talk)

static func visitor_conversation(home,id: String,year: int,actor: String) -> void:
	if Festivals.local_guest(home.game,id) != actor:
		show(home,id,year)
		return
	var event: Dictionary = Festivals.catalogue()[id]
	if Story.active(home.game) and actor in ["Jeanette Voerman","Therese Voerman"]:
		var night: Dictionary = home.game.Asylum.ladder_night(home.game)
		var part: String = actor.get_slice(" ",0).to_lower()
		if night.get("host","") == part and night.get("stage","") in ["accepted","declined"]:
			var key := "fest/later/"+part+("_stayed" if night.stage == "accepted" else "_left")
			StoryView.scene(home,Story.lines(key),load(Festivals.backdrop(id,"interior")),show.bind(home,id,year))
			return
	if home.game.NightRoster.see(home.game,actor,id): home.commit()
	conversation(home,id,year,actor,"Visitor",event.locals[actor],show.bind(home,id,year))

static func rules(home,id: String,year: int) -> void:
	var event: Dictionary = Festivals.catalogue()[id]
	if home.game.Ladder.active(home.game):
		show_text(home,id,year,event.competition.to_upper(),[event.get("ladder_fixture",event.fixture),
			"Enter up to %d times while the festival is open. Play each new round when you’re ready. You can leave and return between rounds." % Festivals.LADDER_ENTRY_LIMIT,
			visit_status(home.game,id)])
		return
	var dates := PackedStringArray()
	var edition := Festivals.part(home.game,id,year)
	var fixtures: Array = edition.get("fixtures",event.rounds.map(func(offset): return Festivals.first_night(id,year)+int(offset)))
	for night: int in fixtures:
		var date := Festivals.HISTORY.date_for_night(night,false)
		if not date in dates: dates.append(date)
	show_text(home,id,year,event.competition.to_upper(),[event.fixture,"Fixture dates\n"+" · ".join(dates),Festivals.ENTRY_RULE,
		"Official results are kept for this edition. A loss leaves the other festival activities available."])

static func prizes(home,id: String,year: int) -> void:
	var event := setting(home,id,year,show.bind(home,id,year))
	var front = home.front
	var ladder: bool = home.game.Ladder.active(home.game)
	HUD.plate(front.ui,Rect2(157,108,646,435))
	front.words("FESTIVAL PRIZES",Rect2(181,129,598,40),25,GOLD)
	var prizes := [
		["attire",event.attire,"Earn it by taking part. Wear it from your apartment wardrobe."],
		["legendary",event.legendary,"Win the competition. Find it in your collection."],
		["souvenir",event.souvenir[0],"Solve the Cassino puzzle here. Find it in your collection." if ladder else "Earn it in the activity. Find it in your collection."]
	]
	for index in prizes.size():
		var prize: Array = prizes[index]
		var y := 174+index*86
		var souvenir_note: String = event.ladder_souvenir_note if ladder else event.souvenir[1]
		var tip: String = prize[1]+"\n"+(souvenir_note+"\n" if prize[0] == "souvenir" else "")+prize[2]
		var ink: Color = Items.colour(prize[1])
		if ladder:
			if prize[0] == "attire":
				tip = home.game.Wardrobe.use_tooltip(home.game,int(event.garment))
				prize[2] = "Earn it by taking part. "+tip.get_slice("\n",1)
			else:
				var item := Festivals.keepsake_reward(id,year if prize[0] == "souvenir" else -1)
				ink = Loot.COLOURS[item.tier]
				tip = Loot.tooltip(item,"",true)+"\n"+prize[2]
		Loot.hover(front.picture(Festivals.artwork(id,prize[0]),Rect2(199,y,71,70)),tip)
		Loot.hover(front.words(prize[1],Rect2(293,y,479,29),19,ink),tip)
		front.words(prize[2],Rect2(293,y+29,479,56),16,PAPER)
	var credit_tip: String = "Solving the puzzle pays 4 credits. The competition winner also receives a drinks voucher." if ladder else (
		event.credit_tip+" The winner also receives a drinks voucher.")
	front.words(credit_tip,Rect2(184,435,589,50),16,PAPER)
	if not home.game.QuestRewards.pending(home.game).is_empty():
		front.action("REVIEW REWARDS",Rect2(184,482,295,35),front.present_quest_reward.bind(weakref(home.game)))

static func journal(home,id: String,year: int) -> void:
	home.front.open_campaign_journal(Festivals.key(id,year))

static func watch(home,id: String,year: int,selected := -1) -> void:
	var event: Dictionary = Festivals.catalogue()[id]
	var acts: Array = event.acts
	var edition := Festivals.part(home.game,id,year)
	var ladder: bool = home.game.Ladder.active(home.game)
	var act: int
	if ladder:
		act = clampi(selected if selected >= 0 else int(edition.get("act_seen",0)),0,acts.size()-1)
	else:
		var day: int = home.game.apartment().night-Festivals.first_night(id,year)
		var count: int = Festivals.catalogue()[id].opening[2]
		act = mini(acts.size()-1,floori(float(day)*acts.size()/count))
	edition.act_seen = act
	edition.get_or_add("viewed_acts",{})[str(act)] = home.game.apartment().night
	var first_visit := Festivals.programme(home.game,id,year)
	home.commit()
	var line: String = event.get("ladder_act_lines",{}).get(str(act),acts[act]) if ladder else acts[act]
	show_text(home,id,year,event.watch_title.to_upper(),[line],true)
	home.front.action("SIT AND WATCH",Rect2(223,452,250,38),idle.bind(home,id,year))
	if ladder and act+1 < acts.size():
		home.front.action("NEXT ACT",Rect2(487,452,250,38),watch.bind(home,id,year,act+1))
	if first_visit: home.front.present_quest_reward.call_deferred(weakref(home.game))

static func idle(home,id: String,year: int) -> void:
	var art: String = Festivals.backdrop(id,"interior")
	home.canvas("home_festival_idle",load(art))
	Stage.animate_room(home.front.background,art.get_file().get_basename(),home.front.settings.values.motion)
	var back := watch.bind(home,id,year)
	home.front.ui.set_meta("explore_location",true)
	home.front.ui.set_meta("menu_back",back)
	var caption := "BACK TO THE RAIL" if id == "big_top" else "BACK TO PROGRAMME"
	var button: Button = home.front.action(caption,Rect2(695,539,230,35),back)
	button.tooltip_text = "Stay as long as you wish." if home.game.Ladder.active(home.game) else "Stay as long as you wish. The festival date advances when you rest at home."

static func save_activity(home,previous: Dictionary) -> bool:
	if home.commit(): return true
	var game: CassinoCampaign = home.game
	game.profile = previous
	game.capture_snapshot()
	return false

static func save_attempt(home,id: String,year: int,attempt: Dictionary) -> bool:
	var previous: Dictionary = home.game.profile.duplicate(true)
	Festivals.part(home.game,id,year).activity_attempt = attempt
	return save_activity(home,previous)

static func midway(home,id: String,year: int,feedback := "") -> void:
	var edition := Festivals.part(home.game,id,year)
	var attempt: Dictionary = edition.get("activity_attempt",{})
	var throws := int(attempt.get("throws",0))
	var score := int(attempt.get("landed",0))
	var timed: bool = home.front.settings.values.motion
	var instruction := "Throw when the moving pointer is inside the marked band." if timed else "Move the aim into the marked band, then throw. The pointer stays where you leave it."
	show_text(home,id,year,Festivals.catalogue()[id].game,[instruction,"Throws %d/3   ·   Rings landed %d" % [throws,score],feedback])
	var lane := ProgressBar.new()
	lane.name = "RingAim"
	lane.show_percentage = false
	if not timed: lane.value = [16,78,29][throws]
	lane.position = Vector2(225,355)
	lane.size = Vector2(510,24)
	home.front.ui.add_child(lane)
	var target := Panel.new()
	target.position = Vector2(429,351)
	target.size = Vector2(102,32)
	target.mouse_filter = Control.MOUSE_FILTER_IGNORE
	target.add_theme_stylebox_override("panel",HUD.frame(Color.TRANSPARENT,GOLD,2))
	home.front.ui.add_child(target)
	var pointer := ColorRect.new()
	pointer.color = GOLD
	pointer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pointer.position = Vector2(223.0+lane.value*5.1,351)
	pointer.size = Vector2(4,32)
	home.front.ui.add_child(pointer)
	lane.value_changed.connect(func(value: float): pointer.position.x = 223.0+value*5.1)
	if timed:
		var slide := lane.create_tween().set_loops().set_trans(Tween.TRANS_LINEAR)
		slide.tween_property(lane,"value",100.0,1.55-throws*.18)
		slide.tween_property(lane,"value",0.0,1.55-throws*.18)
	var throw_area := Rect2(568,416,165,42) if not timed else Rect2(225,416,229,42)
	var throw_button: Button = home.front.action("THROW RING",throw_area,func():
		var landed := absf(lane.value-50.0) <= 10.0
		var total := score+int(landed)
		if throws < 2:
			var saved := save_attempt(home,id,year,{"throws":throws+1,"landed":total})
			var result := "The ring lands." if landed else "The ring misses."
			midway(home,id,year,result if saved else "Couldn’t save that throw. Try again.")
		else:
			var previous: Dictionary = home.game.profile.duplicate(true)
			edition.erase("activity_attempt")
			edition.best = maxi(edition.get("best",0),total)
			var first_visit := Festivals.programme(home.game,id,year)
			var credited := total >= 2 and Festivals.award_activity(home.game,id,year)
			if not save_activity(home,previous):
				midway(home,id,year,"Couldn’t save that throw. Try again.")
				return
			var result := "%d of three rings landed. Your best for this edition is %d." % [total,edition.best]
			if credited: result += " The stallkeeper pays you four credits."
			show(home,id,year,result)
			if first_visit or credited: home.front.present_quest_reward.call_deferred(weakref(home.game)))
	if timed:
		throw_button.grab_focus()
	else:
		var left: Button = home.front.action("AIM LEFT",Rect2(225,416,156,42),func(): lane.value -= 10)
		var right: Button = home.front.action("AIM RIGHT",Rect2(396,416,156,42),func(): lane.value += 10)
		left.focus_neighbor_right = left.get_path_to(right)
		right.focus_neighbor_left = right.get_path_to(left)
		right.focus_neighbor_right = right.get_path_to(throw_button)
		throw_button.focus_neighbor_left = throw_button.get_path_to(right)
		left.grab_focus()

static func weigh_lot(home,id: String,year: int,feedback := "",focus := 0) -> void:
	var lots: Array = Festivals.catalogue()[id].lots
	var edition := Festivals.part(home.game,id,year)
	var attempt: Dictionary = edition.get("activity_attempt",{})
	var lot_index := int(attempt.get("lot",0))
	var selected: Array = attempt.get("weights",[])
	var lot: Dictionary = lots[lot_index]
	var total: int = selected.reduce(func(sum,value): return sum+int(value),0)
	var line := "Match the lot using each brass weight at most once. Then call Nasser to check the scale."
	show_text(home,id,year,"BALANCE THE LOTS",[line,"Lot %d of %d · %s · %d oz\nWeights on the scale · %d oz" % [lot_index+1,lots.size(),lot.name,lot.target,total],feedback])
	for i in lot.weights.size():
		var weight: int = lot.weights[i]
		var key: Button = home.front.action(("%d oz ✓" if weight in selected else "%d oz") % weight,Rect2(223+i*128,368,120,39),func():
			var next := selected.duplicate()
			if weight in next: next.erase(weight)
			else: next.append(weight)
			var saved := save_attempt(home,id,year,{"lot":lot_index,"weights":next})
			weigh_lot(home,id,year,"" if saved else "Couldn’t save the scale. Try again.",i))
		if i == focus: key.grab_focus()
	var check: Button = home.front.action("CHECK THE SCALE",Rect2(223,430,243,42),func():
		if total != int(lot.target):
			weigh_lot(home,id,year,"The weight pan is too %s. Adjust the weights." % ("light" if total < int(lot.target) else "heavy"),-2)
			return
		var previous: Dictionary = home.game.profile.duplicate(true)
		var completed := lot_index+1
		if lot_index < lots.size()-1:
			edition.activity_attempt = {"lot":completed}
			var next_line := "The last lot balanced. Nasser clears the pan for the next one."
			if completed == 2:
				edition.best = maxi(2,edition.get("best",0))
				if Festivals.award_activity(home.game,id,year):
					next_line = "Both lots balanced. Four credits paid."
			var saved := save_activity(home,previous)
			weigh_lot(home,id,year,next_line if saved else "Couldn’t save your answer. Try again.")
		else:
			edition.erase("activity_attempt")
			edition.best = maxi(completed,edition.get("best",0))
			var first_visit := Festivals.programme(home.game,id,year)
			var message := "Nasser signs for all three lots."
			if not save_activity(home,previous):
				weigh_lot(home,id,year,"Couldn’t save your answer. Try again.")
				return
			show(home,id,year,message)
			if first_visit or edition.has("midway_paid"): home.front.present_quest_reward.call_deferred(weakref(home.game)))
	var reset: Button = home.front.action("RESET THE PAN",Rect2(498,430,239,42),func():
		var saved := save_attempt(home,id,year,{"lot":lot_index})
		weigh_lot(home,id,year,"" if saved else "Couldn’t save the scale. Try again.",-1))
	if focus == -1: reset.grab_focus()
	elif focus == -2: check.grab_focus()

static func practise_valves(home,id: String,year: int,feedback := "") -> void:
	var event: Dictionary = Festivals.catalogue()[id]
	var drills: Array = event.drills
	var edition := Festivals.part(home.game,id,year)
	var attempt: Dictionary = edition.get("activity_attempt",{})
	var index := int(attempt.get("drill",0))
	var step := int(attempt.get("step",0))
	var drill: Dictionary = drills[index]
	show_text(home,id,year,drill.title,[drill.prompt,feedback,"Run %d of %d  ·  Step %d of %d" % [index+1,drills.size(),step+1,drill.order.size()]])
	for position in drill.actions.size():
		var key: Button = home.front.action(drill.actions[position],Rect2(223,346+position*44,512,38),func():
			if position != int(drill.order[step]):
				var saved := save_attempt(home,id,year,{"drill":index})
				practise_valves(home,id,year,drill.fail if saved else "Couldn’t save the practice run. Try again.")
				return
			if step+1 < drill.order.size():
				var saved := save_attempt(home,id,year,{"drill":index,"step":step+1})
				practise_valves(home,id,year,drill.actions[position]+" · "+event.drill_step if saved else "Couldn’t save your action. Try again.")
				return
			if index+1 < drills.size():
				var saved := save_attempt(home,id,year,{"drill":index+1})
				practise_valves(home,id,year,event.drill_next if saved else "Couldn’t save your action. Try again.")
				return
			var previous: Dictionary = home.game.profile.duplicate(true)
			edition.erase("activity_attempt")
			edition.best = drills.size()
			var first_visit := Festivals.programme(home.game,id,year)
			var result: String = event.drill_done
			var paid := Festivals.award_activity(home.game,id,year)
			if paid: result += " You earn four credits."
			if not save_activity(home,previous):
				practise_valves(home,id,year,"Couldn’t save your action. Try again.")
				return
			show(home,id,year,result)
			if first_visit or paid: home.front.present_quest_reward.call_deferred(weakref(home.game)))
		if position == 0: key.grab_focus()

static func puzzle(home,id: String,year: int,feedback := "") -> void:
	var event: Dictionary = Festivals.catalogue()[id]
	var edition := Festivals.part(home.game,id,year)
	var questions: Array = event.puzzles
	var step: int = edition.get("puzzle_step",0)
	var question: Dictionary = questions[step]
	var copy := ["%s · %d of %d" % [question.name,step+1,questions.size()],question.prompt]
	if not feedback.is_empty(): copy.append(feedback)
	setting(home,id,year,show.bind(home,id,year))
	HUD.plate(home.front.ui,Rect2(119,112,722,425))
	home.front.words(event.game.to_upper(),Rect2(144,130,672,36),25,GOLD)
	home.text_page(copy,Rect2(145,179,670,146),18,PAPER)
	for index in question.choices.size():
		var action: Button = home.front.action(question.choices[index],Rect2(145,334+index*57,670,51),
			resolve_puzzle.bind(home,id,year,step,index))
		action.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if index == 0: action.grab_focus()

static func resolve_puzzle(home,id: String,year: int,step: int,choice: int) -> void:
	var game: CassinoCampaign = home.game
	var edition := Festivals.part(game,id,year)
	if int(edition.get("puzzle_step",0)) != step: return
	var questions: Array = Festivals.catalogue()[id].puzzles
	var question: Dictionary = questions[step]
	if choice != int(question.answer):
		puzzle(home,id,year,question.wrong)
		return
	var previous := game.profile.duplicate(true)
	var finished := step+1 >= questions.size()
	var paid := false
	if finished:
		edition.erase("puzzle_step")
		edition.best = questions.size()
		Festivals.programme(game,id,year)
		paid = Festivals.award_activity(game,id,year)
	else:
		edition.puzzle_step = step+1
	if not home.commit():
		game.profile = previous
		game.capture_snapshot()
		puzzle(home,id,year,"Couldn’t save your answer. Try again.")
	elif finished:
		var message: String = Festivals.catalogue()[id].get("puzzle_done",question.feedback)
		if paid: message += " You earn four credits."
		show(home,id,year,message)
		home.front.present_quest_reward.call_deferred(weakref(game))
	else:
		puzzle(home,id,year,question.feedback)

static func seat(home,id: String,year: int) -> void:
	var game: CassinoCampaign = home.game
	var edition := Festivals.part(game,id,year)
	var before := game.profile.duplicate(true)
	if not Festivals.booked(game,id,year,edition):
		var registered := Festivals.enrol(game,id,year)
		if registered and not home.commit():
			game.profile = before
			game.capture_snapshot()
			show(home,id,year,"Your entry couldn’t be saved. Try again.")
			return
		show(home,id,year)
		return
	var career := game.state
	if Festivals.enter_fixture(game,id,year):
		if not game.Ladder.active(game) and not home.commit():
			game.profile = before
			game.state = career
			game.capture_snapshot()
			show(home,id,year,"Your seat couldn’t be saved. Try again.")
			return
		var launch := func():
			home.front.launch(game)
			if is_instance_valid(home.front.table):
				home.front.table.set_meta("festival_return",[career,id,year])
		var opponent: String = game.state.players[1].name
		if Story.active(game): edition.story_opponent = opponent
		if Story.active(game) and not edition.get("story_before",false):
			var stage := festival_stage(id)
			var key := "fest/"+stage
			var rows := Story.lines(key+"/between")+Story.lines(key+"/before")
			# These optional lines cannot anticipate the signed Palace account.
			if stage == "later" and not game.profile.ladder.titles.has("casino"):
				rows = [["{opponent}","Looking forward to this. Shall we?"]]
			edition.story_before = true
			StoryView.scene(home,rows,load(Festivals.backdrop(id,"interior")),launch,festival_context(game,id,opponent))
		else: launch.call()
	else:
		show(home,id,year,"The competition table could not be opened. Try again.")

static func festival_stage(id: String) -> String:
	return Story.DATA.data.festival_stages.get(id,"early")

static func festival_context(game, id: String, opponent: String) -> Dictionary:
	var event: Dictionary = Festivals.catalogue()[id]
	var crew: Array = Festivals.programme_cast(game,id)
	var first: String = crew[0].name if not crew.is_empty() else str(event.cast[0].name)
	var second: String = crew[1].name if crew.size() > 1 else first
	var losses: int = game.profile.ladder.results.filter(func(result): return result.kind == "boss" and result.outcome != "win").size()
	return {"organiser":first,"stallholder":second,"opponent":opponent if opponent != "" else first,
		"festival_record":"Is it true you've never lost a title match?" if losses == 0 else
		"Did you really get back in after losing %d title match%s?" % [losses,"" if losses == 1 else "es"]}

static func festival_story(home,id: String,year: int,phase: String,continuation: Callable,opponent := "") -> bool:
	var marker := "story_"+phase
	var stage := festival_stage(id)
	var prefix := "fest/"+stage
	var rows := Story.lines(prefix+"/arrival").duplicate() if phase == "arrival" else Story.lines(prefix+"/won")+Story.lines(prefix+"/close")
	if phase == "arrival" and stage == "later":
		var event: Dictionary = Festivals.catalogue()[id]
		var prior: Array = home.game.profile.ladder.results
		for name: String in event.ladder_opponents:
			if prior.any(func(result): return name in result.get("opponents",[])):
				opponent = name
				break
		if opponent.is_empty(): rows = rows.slice(0,4)
	if phase == "closing" and stage == "later" and not home.game.profile.ladder.titles.has("vault"):
		rows = [["{opponent}","Well played."]]+Story.lines(prefix+"/close")
	if rows.is_empty(): return false
	var ready := func():
		var record := Festivals.part(home.game,id,year)
		record[marker] = true
		if home.game.save() != OK:
			record.erase(marker)
			show(home,id,year,"Couldn’t record this conversation. Try again.")
		else: continuation.call()
	StoryView.scene(home,rows,load(Festivals.backdrop(id,"interior")),ready,festival_context(home.game,id,opponent))
	return true
