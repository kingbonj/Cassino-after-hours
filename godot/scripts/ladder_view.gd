extends RefCounted
## The apartment and matched fixtures share this presentation of the current career.
const Ladder = preload("res://scripts/ladder.gd")
const FishingGear = Ladder.FishingGear
const Festivals = preload("res://scripts/festivals.gd")
const FestivalView = preload("res://scripts/festival_view.gd")
const ItemNames = preload("res://scripts/item_names.gd")
const Gazette = preload("res://scripts/harbour_gazette.gd")
const DialogueActions = preload("res://scripts/dialogue_actions.gd")
const Indicators = preload("res://scripts/quest_indicators.gd")
const HUD = preload("res://scripts/brass_hud.gd")
const DrinkCards = preload("res://scripts/drink_cards.gd")
const Speech = preload("res://scripts/spoken_text.gd")
const TideView = preload("res://scripts/ladder_tide_view.gd")
const Story = Ladder.Story
const StoryView = preload("res://scripts/ladder_story_view.gd")
const StoryFinale = preload("res://scripts/ladder_story_finale.gd")
const Gold = Color("#edc279")
const Paper = Color("#f5e6c8")
const Dark = Color("#241824ed")

static func room(home, message := "") -> void:
	var game = home.game
	var front = home.front
	var run := Ladder.book(game)
	if Ladder.complete(game) and run.get("closing_pending",false):
		closing_scene(home)
		return
	if not Story.pending(game).is_empty():
		story_pending(home,room.bind(home,message))
		return
	if game.Asylum.ladder_night_pending(game):
		asylum_night(home)
		return
	if TideView.interrupt(home,room.bind(home,message)): return
	if not Ladder.title_upgrade(game).is_empty():
		show_title_upgrade(home)
		return
	if Story.active(game) and Story.book(game).get("tide_departure",false):
		var story := Story.book(game)
		story.erase("tide_departure")
		if game.save() == OK:
			TideView.travel(home)
			return
		story.tide_departure = true
		message = "Couldn’t save the departure. You can still travel to the Observatory."
	home.canvas("home",home.ROOM)
	HUD.plate(front.ui,Rect2(50,30,379,96),HUD.LACQUER,HUD.BRASS).name = "ApartmentProfile"
	var portrait: Button = front.action("",Rect2(59,42,68,68),record.bind(home))
	portrait.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	portrait.accessibility_name = "Career record"
	portrait.tooltip_text = "Career record, equipment and results"
	var art: TextureRect = front.picture(game.backstories.portrait(game.profile),Rect2(62,45,62,62))
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.Asylum.apply_appearance(game,art)
	HUD.rule(front.ui,Rect2(137,43,1,67))
	front.words("YOUR APARTMENT",Rect2(149,35,265,26),20,Gold)
	HUD.rule(front.ui,Rect2(149,63,261,1))
	var name: Label = front.words(game.persona_name(),Rect2(149,68,265,24),front.Settings.reading_size(17),Paper)
	name.name = "CareerPlayerName"
	HUD.fit_label(name)
	var stats := "%d credits · %d of %d titles" % [run.credits,run.titles.size(),Ladder.title_count()]
	var date := Festivals.HISTORY.date_for_night(game.apartment().night)
	var detail: Label = front.words(stats+" · "+date,Rect2(149,91,265,26),14,Paper)
	HUD.fit_label(detail,11)
	var champion := Ladder.complete(game)
	var next: String = "CHAMPION’S EDITION" if champion else "RESUME MATCH" if Ladder.has_saved_fixture(game) else "PLAY NEXT MATCH"
	var play := DialogueActions.text_button(front,next,Rect2(610,38,279,44),champion_edition.bind(home) if champion else next_match.bind(home),HUD.ActionStyle.PLAY,true)
	play.grab_focus()
	if champion:
		DialogueActions.text_button(front,"PLAY EXHIBITION",Rect2(610,91,279,34),next_match.bind(home),HUD.ActionStyle.STANDARD,true)
		if Ladder.TideRoute.can_visit(game) or (Story.active(game) and Ladder.TideRoute.defeated(game)):
			var finished := Ladder.TideRoute.book(game).has("ending")
			DialogueActions.text_button(front,"THE MORNING COUNT" if finished else "TIDE OBSERVATORY",Rect2(610,134,279,34),
				TideView.ending.bind(home) if finished else TideView.travel.bind(home),HUD.ActionStyle.STANDARD,true).name = "SecretTideRoute"
		if Story.active(game) and Story.book(game).get("finale","") == "deferred":
			DialogueActions.text_button(front,"RETURN TO NELL",Rect2(610,177,279,34),StoryFinale.return_to_nell.bind(home),HUD.ActionStyle.STANDARD,true)
	var replay := Ladder.exhibition(game) if game.credits_available() < Ladder.fee_due(game) and not Ladder.has_saved_fixture(game) else {}
	if not replay.is_empty():
		var venue := Ladder.venue_for(game,replay)
		var earn := DialogueActions.text_button(front,"EARN CREDITS",Rect2(610,91,279,34),visit_venue.bind(home,true),HUD.ActionStyle.STANDARD,true)
		earn.tooltip_text = "%s · Win an exhibition for %d credits." % [venue.name,Ladder.win_purse(replay)]
	var event := Ladder.available_festival(game)
	var newspaper := DialogueActions.text_button(front,"HARBOUR GAZETTE",Rect2(345,328,215,34),gazette.bind(home))
	newspaper.tooltip_text = "Read the latest title result and browse earlier editions." if event.is_empty() else \
		"Read the Gazette’s notice for %s." % Festivals.catalogue()[event].name
	DialogueActions.text_button(front,"PUZZLE BOOK",Rect2(345,376,202,34),puzzles.bind(home))
	var quiet_post: bool = game.Asylum.ladder_night(game).get("stage","") != "letter"
	var post_button := DialogueActions.text_button(front,"POST",Rect2(768,430,117,34),post.bind(home),
		HUD.ActionStyle.STANDARD if quiet_post else HUD.ActionStyle.PLAY,true)
	if not quiet_post: post_button.tooltip_text = "A private invitation from the Asylum."
	DialogueActions.text_button(front,"WIRELESS",Rect2(562,283,155,34),home.radio)
	DialogueActions.text_button(front,"WARDROBE",Rect2(740,249,149,34),loadout.bind(home,Callable(),null,"Wardrobe"))
	DialogueActions.text_button(front,"TROPHY CABINET",Rect2(567,365,198,34),trophies.bind(home))
	DialogueActions.text_button(front,"GO FISHING",Rect2(104,441,169,34),home.pier)
	var actions := [["LOADOUT",loadout.bind(home)],["COLLECTION",collection.bind(home)],["SHOP",shop.bind(home)]]
	if not event.is_empty():
		actions.append(["VISIT FESTIVAL",visit_festival.bind(home,event)])
	HUD.plate(front.ui,Rect2(39,532,882,51),HUD.LACQUER,HUD.BRASS).name = "ApartmentNavigation"
	var x := 49.0
	for row: Array in actions:
		var button := DialogueActions.text_button(front,row[0],Rect2(x,536,172,38),row[1])
		x += button.size.x+10
		if row[0] == "VISIT FESTIVAL": button.tooltip_text = FestivalView.visit_status(game,event)
	DialogueActions.text_button(front,"MAIN MENU",Rect2(751,536,158,38),front.main_menu,HUD.ActionStyle.STANDARD,true)
	if not message.is_empty(): front.words(message,Rect2(67,154,817 if replay.is_empty() else 550,40),17,Paper)

static func champion_edition(home) -> void:
	var issues := Gazette.ladder_editions(home.game)
	var venue: String = Ladder.sheet(Ladder.sheets().size()).venue
	var index := issues.find_custom(func(issue): return issue.site == venue and not issue.result.is_empty())
	if index >= 0: gazette(home,index)
	else: closing_scene(home)

static func closing_scene(home, part := 0, message := "") -> void:
	if Story.active(home.game) and Story.book(home.game).has("finale"):
		StoryFinale.championship(home,message)
		return
	var game = home.game
	var front = home.front
	var result := Ladder.champion_result(game)
	var backdrop := backdrop_for(game,game.venue_at(Ladder.sheets().size()))
	var lines := ["The clerk has the book. Leave the count as it stands.\n\nWould you take the cup out through the front? They’ve waited long enough to see who got it.",
		"They’ll have your name in the paper before I get this room locked. If they ask about a rematch, tell them I’m relaying the cloth."]
	if part == 1 and Ladder.TideRoute.book(game).get("cutoff","") == "qualified":
		lines[1] = "Wait. There’s one thing in the drawer that goes with what you’ve been collecting. Here. Mind the little stem."
		if Ladder.TideRoute.can_visit(game):
			lines[1] += " Set the egg level a moment. There. The pointer’s settled on the Tide Observatory. Take it with you."
	home.conversation("ladder_closing","The Host","The Host",backdrop)
	var count := "%d–%d at the last table" % [result.best,result.runner] if result.has("runner") else "The championship is yours"
	front.words(count,Rect2(393,137,495,32),20,Gold).name = "ClosingCount"
	home.text_page([lines[part]],Rect2(393,177,495,238),19,Paper)
	if not message.is_empty(): front.words(message,Rect2(393,418,495,36),16,Paper)
	var go := closing_scene.bind(home,1) if part == 0 else close_championship.bind(home)
	front.ui.set_meta("menu_back",close_championship.bind(home))
	DialogueActions.install_skip(front.ui.get_node("DialogueBox"),close_championship.bind(home))
	DialogueActions.text_button(front,"CONTINUE" if part == 0 else "TAKE THE CUP HOME",Rect2(641,479,250,38),go,HUD.ActionStyle.PLAY,true).grab_focus()

static func close_championship(home) -> void:
	var run := Ladder.book(home.game)
	if run.get("closing_pending",false):
		run.erase("closing_pending")
		if home.game.save() != OK:
			run.closing_pending = true
			closing_scene(home,1,"Couldn’t save. Try again.")
			return
	room(home)

static func asylum_night(home, message := "") -> void:
	var game = home.game
	var front = home.front
	var night: Dictionary = game.Asylum.ladder_night(game)
	var stage: String = night.stage
	var actor: String = game.guests.cast[night.host].name
	if Story.active(game) and not night.get("return_visit",false):
		story_asylum_night(home,night,actor,message)
		return
	var copy: Dictionary = Ladder.asylum().after_hours[night.host]
	var offer_key := "return_offer" if night.get("return_visit",false) else "offer"
	var lines: Array = [copy[offer_key] if stage == "offer" else copy.decline]
	var waking := stage == "waking"
	if waking:
		lines = ["Your fingers feel cold against the sheets. Far below, a key turns. You can count the stops in the lock.",
			copy.waking]
	var setting: Texture2D = load(game.Asylum.SUITE if waking or night.get("return_visit",false) else game.Asylum.PRIVATE)
	home.conversation("ladder_asylum_night",actor,actor,setting,stage == "offer")
	home.text_page(lines,Rect2(388,145,510,227 if waking else 301),19,Paper)
	if waking:
		front.words(game.Asylum.SWEEP_SIGHT,Rect2(388,384,510,66),16,Indicators.ROMANCE).name = "VampireSightAdvice"
	if not message.is_empty(): front.words(message,Rect2(388,453,510,24),15,Paper)
	if stage == "offer":
		var stay := DialogueActions.text_button(front,"STAY THE NIGHT",Rect2(388,479,248,38),advance_asylum_night.bind(home,"waking"),HUD.ActionStyle.PLAY)
		var leave := DialogueActions.text_button(front,"GO HOME",Rect2(648,479,250,38),advance_asylum_night.bind(home,"farewell"),HUD.ActionStyle.QUIET,true)
		Indicators.decision(stay)
		Indicators.decision(leave)
		leave.grab_focus()
		return
	var next := advance_asylum_night.bind(home,"accepted" if waking else "declined")
	front.ui.set_meta("menu_back",next)
	DialogueActions.install_skip(front.ui.get_node("DialogueBox"),next)
	DialogueActions.text_button(front,"CONTINUE",Rect2(648,479,250,38),next,HUD.ActionStyle.PLAY,true).grab_focus()

static func advance_asylum_night(home, next: String) -> void:
	var error: Error = home.game.Asylum.advance_ladder_night(home.game,next)
	if error != OK:
		if next == "offer": post(home,-1,"Couldn’t save the visit. Try again.")
		else: asylum_night(home,"Couldn’t save your choice. Try again.")
	elif next in ["accepted","declined"]: room(home)
	else: asylum_night(home)

static func record(home) -> void:
	var game = home.game
	var front = home.front
	var run := Ladder.book(game)
	home.folio("ladder_record",game.persona_name()+" · Career record")
	var best := 0
	for result: Dictionary in run.results:
		best = maxi(best,int(result.score))
	var keepsake := Ladder.keepsake_name(game)
	var status := "Champion of Cloverleaf" if Ladder.complete(game) else "Next venue · "+str(Ladder.venue_for(game,Ladder.next_fixture(game)).name)
	var lines := [status,
		"%d titles · %d wins · %d losses · %d draws · %d forfeits" % [run.titles.size(),run.wins,run.losses,run.draws,run.forfeits],
		"Best campaign tally · %d     |     Wallet · %d credits" % [best,run.credits],
		"Deck · %s     |     Wearing · %s" % [game.color(game.profile.active).name,game.Wardrobe.name_for(game,int(game.apartment().outfit))],
		"Keepsake · "+(keepsake if not keepsake.is_empty() else "None equipped")]
	if game.Asylum.turned(game): lines.append(game.Asylum.SWEEP_SIGHT)
	if run.has("unmodified_clear"):
		lines.append("The Unmarked Deck · %s clear recorded" % game.color(run.unmodified_clear).name)
	elif not Ladder.fixed_deck(game).is_empty():
		lines.append("The Unmarked Deck · Card upgrades are disabled for this challenge.")
	home.text_page(lines,Rect2(138,128,680,309),18,Paper)
	front.action("LOADOUT",Rect2(136,478,233,40),loadout.bind(home))
	front.action("TROPHY CABINET",Rect2(581,478,237,40),trophies.bind(home))

static func next_match(home) -> void:
	if Ladder.resume(home.game): home.front.launch(home.game)
	elif not Story.pending(home.game).is_empty() or home.game.Asylum.ladder_night_pending(home.game) \
			or (Story.active(home.game) and (Ladder.TideRoute.intro_due(home.game) or not Ladder.TideRoute.offer(home.game).is_empty())):
		room(home)
	else: visit_venue(home)

static func puzzles(home) -> void:
	home.canvas("home_ladder_puzzles",home.ROOM)
	home.front.present_puzzles(home.game,home.room)

static func visit_festival(home,id: String) -> void:
	if not Ladder.festival_available(home.game,id):
		room(home,"The festival has closed.")
		return
	FestivalView.travel(home,id,Ladder.festival_year(home.game,id))

static func visit_venue(home, extra := false) -> void:
	var game = home.game
	var match_data := Ladder.upcoming(game,extra)
	if match_data.is_empty():
		room(home,"Win your first title to open exhibitions.")
		return
	if match_data.kind == "exhibition" and Ladder.TideRoute.encore_due(game):
		TideView.encore(home,visit_venue.bind(home,extra))
		return
	var venue := Ladder.venue_for(game,match_data)
	if Ladder.book(game).welcomed.has(venue.id):
		fixture(home,extra)
		return
	var route: Dictionary = home.front.Journeys.destination(game,venue)
	home.walk(true,welcome.bind(home,extra),route)

static func backdrop_for(game, venue: Dictionary) -> Texture2D:
	return load(game.Asylum.PRIVATE if venue.id == "asylum" else "res://assets/generated/venue_%s.png" % venue.id)

static func fixture_title(fixture: Dictionary) -> String:
	match fixture.kind:
		"exhibition": return "Exhibition"
		"boss": return "Title match"
		_:
			var qualifier := "Qualifier %d of %d" % [fixture.number,Ladder.sheet(fixture.level).qualifiers.size()]
			var focus: Dictionary = Ladder.HEAT_FOCUS.get(fixture.get("focus",""),{})
			return qualifier if focus.is_empty() else qualifier+" · "+focus.name

static func dialogue(home, actor: String, lines: Array, backdrop: Texture2D, next: Callable) -> void:
	home.conversation("ladder_dialogue",actor,actor,backdrop)
	home.text_page(lines,Rect2(388,146,510,312),19,Paper)
	var front = home.front
	front.ui.set_meta("menu_back",next)
	DialogueActions.install_skip(front.ui.get_node("DialogueBox"),next)
	DialogueActions.text_button(front,"CONTINUE",Rect2(648,479,250,38),next,HUD.ActionStyle.PLAY,true).grab_focus()

static func welcome(home, extra: bool) -> void:
	var game = home.game
	var match_data := Ladder.upcoming(game,extra)
	var venue := Ladder.venue_for(game,match_data)
	var greeting: Dictionary = {"speaker":"Gallery porter",
		"text":"Blue Note? Mr Ash sent your score with the band’s account. You’re in the gallery upstairs, for Royal Cassino. I’ll find out which of the proprietors is free to take the other chair."} if venue.id == "asylum" else Ladder.sheet(match_data.level).arrival
	var next := func():
		var saved := Ladder.mark_welcomed(game,venue.id) == OK
		fixture(home,extra,"Couldn’t save your arrival. The welcome may play again." if not saved else "")
	var rows := Story.lines(str(venue.id)+"/arrival") if Story.active(game) and not extra else []
	if not rows.is_empty():
		StoryView.scene(home,rows,backdrop_for(game,venue),next)
	else: dialogue(home,greeting.speaker,[greeting.text],backdrop_for(game,venue),next)

static func fixture(home, extra := false, message := "") -> void:
	var game = home.game
	var front = home.front
	var match_data := Ladder.upcoming(game,extra)
	var venue := Ladder.venue_for(game,match_data)
	var backdrop := backdrop_for(game,venue)
	var back := fixture.bind(home,extra)
	var fee := 0 if match_data.kind == "exhibition" else Ladder.fee_due(game)
	home.canvas("home_ladder_fixture",backdrop)
	front.ui.set_meta("menu_back",home.room)
	front.block(Rect2(36,26,470,85),Dark,Gold)
	front.words(venue.name,Rect2(50,31,438,35),25,Gold).name = "FolioTitle"
	front.words("%s · %d credits" % [fixture_title(match_data),game.credits_available()],Rect2(50,71,438,27),17,Paper)
	var brief := Ladder.focus_line(match_data)
	if not brief.is_empty():
		front.block(Rect2(36,118,555,74),Dark,HUD.BRONZE)
		home.text_page([brief],Rect2(50,124,526,62),15,Gold)
	front.action("APARTMENT",Rect2(763,30,161,40),home.room).name = "ApartmentExit"
	if not message.is_empty():
		front.block(Rect2(36,453,888,42),Dark,Gold)
		front.words(message,Rect2(48,460,864,27),16,Paper)
	var ordered := Ladder.bar_order(game,match_data)
	if not ordered.is_empty():
		var order_y := 199 if not brief.is_empty() else 118
		front.block(Rect2(36,order_y,470,34),Dark,Gold)
		front.words("%s ordered for this match" % game.drinks.index[ordered].name,Rect2(50,order_y+4,438,26),16,Paper)
	front.block(Rect2(36,506,888,62),Dark,Gold)
	front.action("LOOK AROUND",Rect2(45,516,153,41),front.observe_scenery).tooltip_text = "Hide the controls. Click or press Escape to return."
	front.action("FIXTURE DETAILS",Rect2(205,516,182,41),fixture_details.bind(home,extra))
	var gear: Button = front.action("LOADOUT",Rect2(394,516,126,41),loadout.bind(home,back,backdrop,"Deck","",extra))
	gear.tooltip_text = Ladder.equipment_preparation(game,match_data)
	front.action("BAR",Rect2(527,516,82,41),bar.bind(home,extra))
	var entry := membership.bind(home,venue.name,backdrop,fee,fixture_title(match_data)) if fee else launch.bind(home,extra,
		fixture.bind(home,extra,"Couldn’t take the seat. Try again."))
	front.action("REQUEST A SEAT" if fee else "TAKE YOUR SEAT",Rect2(627,516,285,41),entry,true).grab_focus()

static func fixture_details(home, extra: bool) -> void:
	var game = home.game
	var front = home.front
	var match_data := Ladder.upcoming(game,extra)
	var venue := Ladder.venue_for(game,match_data)
	var gallery: bool = venue.id == "asylum"
	var title_match: bool = match_data.kind == "boss"
	var back := fixture.bind(home,extra)
	home.canvas("home_ladder_fixture_details",backdrop_for(game,venue))
	front.ui.set_meta("menu_back",back)
	HUD.plate(front.ui,Rect2(59,33,842,529))
	front.words(venue.name,Rect2(82,51,359,40),28,Gold).name = "FolioTitle"
	var variant: String = game.Evenings.variant({"mode":"ladder","ladder_fixture":match_data})
	var format := "Classic Cassino" if variant.is_empty() else variant+" Cassino"
	var seats: String = "Heads-up" if gallery or match_data.opponents.size() == 1 else "%d players" % (match_data.opponents.size()+1)
	front.words("%s · %s · %s" % [fixture_title(match_data),format,seats],Rect2(82,93,620,34),18,Paper).name = "FixtureFormat"
	front.action("BACK TO VENUE",Rect2(682,56,196,38),back,HUD.ActionStyle.QUIET).grab_focus()
	HUD.rule(front.ui,Rect2(82,132,796,1))
	front.words("POSSIBLE OPPONENTS" if gallery else "OPPONENT" if match_data.opponents.size() == 1 else "OPPONENTS",
		Rect2(82,140,373,30),16,Gold)
	front.words("One proprietor is chosen at seating." if gallery else "Hover or select for biography and prizes.",
		Rect2(485,140,393,30),15,Paper)

	var purse := "%d credits" % Ladder.win_purse(match_data)
	var lockbox := Ladder.lockbox_offer(match_data)
	var prizes: Array[String] = [purse+" + any capture bonus",lockbox]
	if title_match:
		var sheet := Ladder.asylum() if gallery else Ladder.sheet(match_data.level)
		prizes.append(sheet.trophy)
		prizes.append(game.Wardrobe.name_for(game,int(sheet.attire)))
	var roster: Array = match_data.opponents
	var left := (960.0-(roster.size()*211.0-13.0))*.5
	var deck_reward := Ladder.title_deck(game,match_data)
	var gallery_prizes := {}
	if gallery and title_match:
		for host: String in game.Asylum.SISTERS:
			var item: Dictionary = game.loot.item(Ladder.asylum_prize_id(host))
			gallery_prizes[game.guests.cast[host].name] = item.name+" ("+Collectibles.effect_text(item,true).trim_suffix(".")+")"
	for index in roster.size():
		var actor: String = roster[index]
		var rewards := prizes.duplicate()
		if gallery_prizes.has(actor): rewards.append(gallery_prizes[actor])
		fixture_opponent(home,actor,Vector2(left+211*index,176),rewards,index,deck_reward)

	var entry := "No entry fee"
	if match_data.kind != "exhibition" and venue.id != Ladder.sheets()[0].venue:
		var fee := Ladder.fee_due(game)
		entry = "Membership paid" if fee == 0 else "One-time membership · %d credits" % fee
	HUD.plate(front.ui,Rect2(82,367,388,184),Dark,HUD.BRONZE)
	HUD.plate(front.ui,Rect2(485,367,393,184),Dark,HUD.BRONZE)
	front.words("MATCH CONDITIONS",Rect2(96,379,360,25),17,Gold)
	front.words(Ladder.advancement_text(match_data),Rect2(96,404,360,24),16,Paper).name = "FixtureTarget"
	var royal := variant == "Royal"
	if royal:
		front.words("Jack 11 · Queen 12 · King 13",Rect2(96,428,360,20),15,Paper).name = "FixtureRoyalRanks"
	var brief := Ladder.focus_line(match_data)
	if title_match:
		brief = "The Cassino count decides the title." if brief.is_empty() else brief
	elif brief.is_empty(): brief = "Win the Cassino count and reach the target."
	if match_data.has("retry_allowance"):
		brief += " The scorer took %d points off your target for finishing first here." % match_data.retry_allowance
	var rules_y := 448 if royal else 436
	var detail: ScrollContainer = home.text_page([brief],Rect2(96,rules_y,360,521-rules_y),15,Paper)
	detail.name = "FixtureRuleDetail"
	front.words(entry,Rect2(96,521,360,22),16,Gold).name = "FixtureEntry"

	front.words("WINNER’S PRIZES",Rect2(499,379,365,25),17,Gold)
	front.words(prizes[0],Rect2(499,405,365,26),16,Paper).name = "FixturePurse"
	front.words(lockbox,Rect2(499,432,365,25),16,Paper).name = "FixtureLockbox"
	var next := "Play again to earn more credits."
	if title_match:
		front.words(prizes[2],Rect2(499,457,365,24),16,Paper).name = "FixtureTitlePrize"
		var award: Label = front.words(prizes[3],Rect2(499,481,365,24),15,ItemNames.colour(prizes[3],Paper,game))
		var outfit := int(Ladder.asylum().attire if gallery else Ladder.sheet(match_data.level).attire)
		Collectibles.hover(award,game.Wardrobe.use_tooltip(game,outfit))
		next = "Title Upgrades unlocked" if not gallery else "One proprietor’s prize per career"
		if not deck_reward.is_empty(): next = "%s deck · Title Upgrades" % game.color(deck_reward).name
	elif match_data.kind == "heat":
		next = "Qualify for the title match." if int(match_data.number) == Ladder.sheet(match_data.level).qualifiers.size() else "Qualify for the next heat."
	if Ladder.host_title(match_data): next = "Cloverleaf Championship title"
	var advance: Label = front.words(next,Rect2(499,506 if title_match else 474,365,25),16,Gold)
	advance.name = "FixtureAdvancement"
	HUD.fit_label(advance)
	var load: Button = front.action("PREVIEW LOADOUT",Rect2(448,56,220,38),
		loadout.bind(home,fixture_details.bind(home,extra),backdrop_for(game,venue),"Deck","",extra),HUD.ActionStyle.QUIET)
	load.tooltip_text = Ladder.equipment_preparation(game,match_data)

static func fixture_opponent(home, actor: String, at: Vector2, prizes: Array, index: int, deck_reward: String) -> void:
	var game = home.game
	var front = home.front
	var name: String = Speech.display_name(actor)
	var bio := DialogueActions.biography(game,actor,"A competitor on Cloverleaf’s Cassino circuit.")
	var reward := "On a win · "+", ".join(prizes)
	var tile := FixtureProfile.new()
	tile.name = "Opponent%d" % index
	tile.position = at
	tile.size = Vector2(198,174)
	tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tile.accessibility_name = "About "+name
	tile.accessibility_description = bio+" "+reward
	tile.tooltip_text = name+"
"+bio+"
"+reward
	HUD.button(tile)
	front.ui.add_child(tile)
	tile.pressed.connect(DialogueActions.show_profile.bind(front.ui,name,bio+"

"+reward,Vector2i(425,238)))
	var portrait: Texture2D = home.conversation_art.texture(actor,"portrait")
	var ink: Color = front.playing_cards.deck_accent(deck_reward,Speech.colour(actor,game))
	if portrait:
		front.block(Rect2(at+Vector2(35,8),Vector2(128,128)),HUD.FELT,HUD.BRONZE if deck_reward.is_empty() else ink)
		front.picture(portrait,Rect2(at+Vector2(38,11),Vector2(122,122))).name = "OpponentPortrait%d" % index
	var label: Label = front.words(name,Rect2(at+Vector2(5,139),Vector2(188,29)),16,Paper,true)
	label.name = "OpponentName%d" % index
	label.add_theme_color_override("font_color",ink)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE

class FixtureProfile extends Button:
	func _make_custom_tooltip(_copy: String) -> Object:
		var frame := PanelContainer.new()
		frame.add_theme_stylebox_override("panel",HUD.inset(HUD.WALNUT,HUD.BRASS,Vector2(12,9)))
		var copy := Label.new()
		copy.custom_minimum_size.x = 310
		copy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		copy.text = tooltip_text
		copy.add_theme_font_override("font",HUD.FONT)
		copy.add_theme_font_size_override("font_size",15)
		copy.add_theme_color_override("font_color",Paper)
		frame.add_child(copy)
		return frame

static func bar(home, extra: bool, message := "") -> void:
	var game = home.game
	var front = home.front
	var match_data := Ladder.upcoming(game,extra)
	var venue := Ladder.venue_for(game,match_data)
	var ordered := Ladder.bar_order(game,match_data)
	var budget := Ladder.bar_budget(game,extra)
	var history := Ladder.drink_history(game)
	var reserved: int = game.credits_available() - budget
	home.canvas("home_ladder_bar",backdrop_for(game,venue))
	var back := fixture.bind(home,extra)
	front.ui.set_meta("menu_back",back)
	HUD.plate(front.ui,Rect2(50,29,860,542)).name = "BarMenu"
	front.words(venue.name+" · Bar",Rect2(73,41,603,42),26,Paper).name = "FolioTitle"
	DialogueActions.text_button(front,"BACK TO VENUE",Rect2(685,44,201,34),back,HUD.ActionStyle.STANDARD,true).grab_focus()
	var balance: Label = front.words("%d credits available" % maxi(0,budget),Rect2(75,83,243,24),17,Gold)
	balance.name = "BarBudget"
	var following := Ladder.following_membership(game)
	if extra and Ladder.fee_due(game) > 0:
		following = {"name":Ladder.venue_for(game,Ladder.next_fixture(game)).name,"fee":Ladder.fee_due(game)}
	if not following.is_empty():
		balance.mouse_filter = Control.MOUSE_FILTER_PASS
		balance.tooltip_text = "Set aside %d credits if you also want to cover your next membership at %s." % [following.fee,following.name]
	if reserved > 0:
		front.words("Membership reserve · %d credits" % reserved,Rect2(322,83,313,24),15,Paper).name = "BarReserve"
	var status := "Served orders multiply qualifier score." if Ladder.is_qualifier(match_data) else "Order here or during your turn."
	if match_data.kind == "boss": status = "Title drinks are refreshments."
	if not ordered.is_empty(): status = "%s reserved for this match." % game.drinks.index[ordered].name
	if not message.is_empty(): status = message
	front.words(status,Rect2(75,109,540,25),15,HUD.TEAL if not ordered.is_empty() and message.is_empty() else Paper).name = "BarStatus"
	var gifts := DialogueActions.text_button(front,"COMPLIMENTARY · "+("ON" if history.accept_gifts else "OFF"),Rect2(595,91,291,34),
		func():
			var error := Ladder.set_complimentary_drinks(game,not history.accept_gifts)
			bar(home,extra,"Couldn’t save the drink preference." if error != OK else ""),HUD.ActionStyle.STANDARD,true)
	gifts.name = "ComplimentaryDrinks"
	gifts.tooltip_text = "Allow staff to bring occasional free drinks. Orders and equipped recipes are served independently."
	HUD.rule(front.ui,Rect2(73,137,814,1))

	var menu := DrinkCards.grid(home.conversation_choices(Rect2(73,147,814,407)))
	for drink: Dictionary in game.drinks.index.values():
		if not game.drinks.available(venue.id,drink) or not game.drinks.unlocked(game.profile,drink): continue
		var order := func():
			var error := Ladder.reserve_drink(game,drink.id,extra)
			bar(home,extra,"Couldn’t place the order. Try again." if error != OK else "")
		var set_tip := ""
		if Ladder.is_qualifier(match_data):
			set_tip = Ladder.Sets.summary(game.profile.active,int(game.apartment().outfit),Collectibles.account(game.profile).equipped,drink.id)
		bar_card(front,menu,drink,Ladder.bar_price(game,drink),budget,ordered,order,match_data,
			Ladder.drink_preparation(match_data,drink,Ladder.complete(game)),set_tip)
	if menu.get_child_count() == 0:
		front.words("The bar has no drinks available for this fixture.",Rect2(73,147,814,33),17,Paper)

static func bar_card(front, menu: GridContainer, drink: Dictionary, price: int, budget: int,
		ordered: String, choose: Callable, fixture: Dictionary, preparation: String, set_tip: String) -> void:
	var reserved: bool = ordered == drink.id
	var duration := DrinkService.campaign_order_duration(drink)
	var delay := int(drink.delay)
	var timing := "%s\nLasts %d round%s" % [
		"Served on seating" if delay == 0 else "Served in %d round%s" % [delay,"" if delay == 1 else "s"],
		duration,"" if duration == 1 else "s"]
	var timing_line := "%s · Lasts %d" % [
		"On seating" if delay == 0 else "In %d rd%s" % [delay,"" if delay == 1 else "s"],duration]
	var caption := "RESERVED" if reserved else "ORDER · %d CR" % price
	var preparation_line := preparation.get_slice(" Pairs with ",0).trim_suffix(" while served.")
	var effect := "Refreshment for the title match." if fixture.kind == "boss" else DrinkService.effect_text(drink,false,Ladder.is_qualifier(fixture))
	if fixture.kind == "boss": preparation_line = ""
	var order := DrinkCards.card(menu,front.art,drink,effect,preparation_line,timing_line,caption,reserved)
	order.pressed.connect(choose)
	order.disabled = not ordered.is_empty() or budget < price
	order.accessibility_name = "%s reserved" % drink.name if reserved else "Order %s for %d credits" % [drink.name,price]
	order.tooltip_text = "%s · %d credits\n%s\n%s" % [drink.name,price,effect,timing]
	if fixture.kind != "boss": order.tooltip_text += "\n"+preparation
	if not set_tip.is_empty(): order.tooltip_text += "\n\n"+set_tip
	order.tooltip_text += "\nAlcoholic" if DrinkService.alcoholic(drink) else "\nAlcohol-free"
	if delay > 0 and (duration == 1 or drink.effect in DrinkService.TIMED_EFFECTS or drink.id in ["soda","coffee"]):
		order.tooltip_text += "\nOrder at the table to use it on your current turn."
	if not ordered.is_empty():
		order.tooltip_text += "
One drink per match."
	elif budget < price:
		order.tooltip_text += "
You have %d credits available for drinks." % maxi(0,budget)

static func membership(home, venue: String, backdrop: Texture2D, fee: int, title: String, message := "") -> void:
	var game = home.game
	var front = home.front
	var balance: int = game.credits_available()
	var shortfall := maxi(0,fee-balance)
	home.canvas("home_ladder_membership",backdrop)
	var back := fixture.bind(home)
	front.ui.set_meta("menu_back",back)
	front.block(Rect2(156,129,648,394 if shortfall else 342),Dark,Gold)
	front.words(venue,Rect2(181,146,591,44),28,Gold)
	front.words(title+" · Venue membership",Rect2(181,199,591,34),20,Gold)
	var funds := "You have %d credits." % balance
	var replay := Ladder.exhibition(game) if shortfall else {}
	if shortfall:
		funds += " You need %d more." % shortfall
		if not replay.is_empty():
			funds += " Win an exhibition at %s for %d credits." % [Ladder.venue_for(game,replay).name,Ladder.win_purse(replay)]
		else:
			funds += " You can earn credits by fishing from the apartment."
	var lines := ["The scorer asks for %d credits. Your membership covers every match here." % fee,funds]
	if not message.is_empty(): lines.append(message)
	home.text_page(lines,Rect2(181,236,591,163),18,Paper)
	var cancel: Button = front.action("BACK TO VENUE",Rect2(181,409,260,42),back)
	var pay: Button = front.action("PAY %d & TAKE YOUR SEAT" % fee,Rect2(459,409,315,42),launch.bind(home,false,
		membership.bind(home,venue,backdrop,fee,title,"Couldn’t save the payment. Try again.")),true)
	pay.disabled = shortfall > 0
	if pay.disabled:
		pay.tooltip_text = "You need %d more credits." % shortfall
		if not replay.is_empty():
			front.action("PLAY FOR CREDITS",Rect2(459,461,315,42),visit_venue.bind(home,true))
	cancel.grab_focus()

static func launch(home, extra: bool, on_error: Callable, reseat := false) -> void:
	var game = home.game
	if Ladder.enter(game,extra) != OK:
		on_error.call()
		return
	var start: Callable = home.front.launch.bind(game)
	var match_data: Dictionary = game.state.ladder_fixture
	if match_data.has("story_intro"):
		if reseat: game.state.ladder_reseat = true
		StoryView.scene(home,match_data.story_intro,backdrop_for(game,game.venue()),start,{},str(match_data.id))
		return
	if reseat:
		game.state.ladder_reseat = true
		start.call_deferred()
		return
	var line: String = match_data.get("intro_line","") if match_data.kind != "exhibition" else ""
	if line.is_empty(): start.call()
	else: dialogue(home,match_data.opponents[0],[line],backdrop_for(game,game.venue()),start)

static func trophies(home, offset := 0) -> void:
	home.folio("ladder_trophies","THE TROPHY CABINET")
	var front = home.front
	var won: Dictionary = Ladder.book(home.game).titles
	front.words("%d of %d titles" % [won.size(),Ladder.title_count()],Rect2(131,115,691,33),22,Gold)
	for i in mini(6,Ladder.title_count()-offset):
		var sheet := Ladder.title_sheet(offset+i)
		var trophy: Dictionary = won.get(sheet.venue,{})
		var x := 124+(i%3)*241
		var y := 167+(i/3)*144
		front.block(Rect2(x,y,225,124),Dark,Gold if not trophy.is_empty() else Color("#685347"))
		if not trophy.is_empty(): front.picture(Ladder.trophy_art(sheet.venue),Rect2(x+70,y+6,85,64))
		front.words(sheet.trophy,Rect2(x+7,y+69,211,27),15,Gold if not trophy.is_empty() else Paper,true)
		var detail := "Pending title" if trophy.is_empty() else "%s · %d pts" % [trophy.champion,trophy.points]
		front.words(detail,Rect2(x+9,y+96,207,21),13,Paper,true)
	if offset > 0: front.action("PREVIOUS SHELF",Rect2(130,490,187,34),trophies.bind(home,offset-6))
	if offset+6 < Ladder.title_count(): front.action("NEXT SHELF",Rect2(666,490,164,34),trophies.bind(home,offset+6))

static func gazette(home, index := -1) -> void:
	var game = home.game
	var front = home.front
	var issues := Gazette.ladder_editions(game)
	index = issues.size()-1 if index < 0 else mini(index,issues.size()-1)
	var issue: Dictionary = issues[index]
	var date := Festivals.HISTORY.date_for_night(issue.night)
	home.gazette_sheet("home_ladder_gazette","No. %d     •     %s     •     ONE PENNY" % [index+1,date],home.room,true)
	var city: Array = Gazette.articles(issue.site)
	if issue.site == "asylum":
		city = ["The porter buys a second pencil",
			"The gallery porter has bought a second pencil so the crowd can have a copy of the score. He will lend neither to the proprietors.",
			"", "", "EVENING COATS BRUSHED. Collect at the lower door. The coat check is quite sufficient."]
	var sports: Dictionary = issue.result
	var match_report: Dictionary = sports.get("match_report",{})
	var sports_lead: bool = not sports.is_empty() and match_report.get("lead",true)
	var headline: String = sports.headline if sports_lead else city[0]
	front.words("CASSINO SPORTING EXTRA" if sports_lead else "THE HARBOUR DESK",Rect2(96,143,766,27),15,home.PRINT_RED)
	home.newspaper_headline(headline,Rect2(96,171,766,61),32,home.PRINT_INK,false,home.PRESS_HEADLINE)
	home.press_rule(Rect2(96,233,766,1))
	home.press_rule(Rect2(551,245,1,242),home.PRINT_INK)
	var reports: Array = [city[1]]
	if not sports.is_empty():
		if sports_lead:
			reports = [sports.text,"%s · %s" % [city[0],city[1]]]
		else:
			reports.append("%s · %s" % [sports.headline,sports.text])
		if match_report.is_empty() and sports.has("scorecard"):
			reports.insert(1,"The official count · "+str(sports.scorecard))
	else:
		reports.append("Opening fixtures · The Copper Cellar is taking names for the qualifying heats. Beatrice Pike holds the house cup.")
	if not match_report.is_empty():
		var read: Button = home.press_button("FULL MATCH REPORT",Rect2(96,450,256,36),gazette_match.bind(home,index,issue))
		read.tooltip_text = "Read the title report and the scorer’s breakdown for this issue."
	home.print_columns(reports,Rect2(96,245,442,196 if not match_report.is_empty() else 242),true)
	var notices: Array = []
	if issue.site == "host" and Story.active(game):
		var story := Story.book(game)
		if story.get("disclosure","") == "gazette":
			notices.append("THE LEONARD ACCOUNT · " + StoryFinale.account("gazette"))
		if story.has("nominee_name"):
			notices.append("OPEN ENTRY · %s will hold next season’s open qualifier." % story.nominee_name)
	var festival := ""
	for notice: Dictionary in issue.notices:
		notices.append("%s · %s" % [notice.headline,notice.text])
		if festival.is_empty(): festival = notice.get("festival","")
	if issue.notices.is_empty() and not str(city[3]).is_empty(): notices.append("At the rail · "+str(city[3]))
	notices.append("Small advertisements · "+str(city[4]))
	home.print_columns(notices,Rect2(570,245,292,242 if festival.is_empty() else 156),true)
	if not festival.is_empty():
		var closing := Ladder.festival_closing_venue(game,festival)
		if Ladder.festival_available(game,festival):
			var deadline: Label = front.words("Open until you win the title at %s." % closing.name,Rect2(570,407,292,37),14,home.PRINT_RED)
			deadline.name = "FestivalNoticeStatus"
			var visit: Button = home.press_button("VISIT FESTIVAL",Rect2(570,450,232,36),visit_festival.bind(home,festival))
			visit.name = "GazetteFestivalVisit"
			visit.tooltip_text = FestivalView.visit_status(game,festival)
		else:
			front.words("FESTIVAL CLOSED",Rect2(570,435,292,35),15,home.PRINT_RED).name = "FestivalNoticeStatus"
	home.press_rule(Rect2(96,496,766,1))
	if index > 0:
		home.press_button("‹  EARLIER ISSUE",Rect2(173,510,201,36),gazette.bind(home,index-1))
	home.press_button("OVERSEAS CABLES",Rect2(380,510,202,36),gazette_cables.bind(home,issue,index))
	if index+1 < issues.size():
		home.press_button("LATER ISSUE  ›",Rect2(593,510,263,36),gazette.bind(home,index+1))

static func gazette_match(home, index: int, issue: Dictionary) -> void:
	var sports: Dictionary = issue.result
	var report: Dictionary = sports.match_report
	var date := Festivals.HISTORY.date_for_night(issue.night)
	home.gazette_sheet("home_ladder_gazette_match","No. %d     •     %s     •     MATCH REPORT" % [index+1,date],gazette.bind(home,index),true)
	home.newspaper_headline(sports.headline,Rect2(96,141,766,69),33,home.PRINT_INK,false,home.PRESS_HEADLINE)
	home.press_rule(Rect2(96,213,766,1))
	var tally: String = sports.scorecard
	var score: Array = ["The signed count · "+tally.replace("   •   ","\n")]
	if not report.hands.is_empty(): score.append(report.hands.front())
	score.append_array(report.score)
	score.append_array(report.hands.slice(1))
	home.print_spread([sports.text] + report.story,score,Rect2(96,226,766,268))

static func gazette_cables(home, issue: Dictionary, index: int) -> void:
	home.gazette_sheet("home_ladder_gazette_cables","OVERSEAS CASSINO     •     FROM OUR CORRESPONDENTS",gazette.bind(home,index),true)
	var cables := Gazette.ladder_cables(home.game,issue)
	if cables.size() <= 2:
		home.print_columns(cables,Rect2(96,152,766,334),true)
		return
	home.press_rule(Rect2(480,151,1,338))
	home.print_columns(cables.slice(0,2),Rect2(96,152,367,334),true)
	home.print_columns(cables.slice(2),Rect2(497,152,365,334),true)

static func post(home, index := -1, message := "") -> void:
	home.folio("ladder_post","LETTERS & DISPATCHES")
	var front = home.front
	var letters: Dictionary = Ladder.book(home.game).letters
	var notes: Array = letters.keys()
	var night: Dictionary = home.game.Asylum.ladder_night(home.game)
	if index < 0 and night.get("stage","") == "letter": index = notes.find("asylum_stay")
	if index < 0: index = notes.size()-1
	if notes.is_empty():
		front.words("The pigeonholes are empty.",Rect2(135,146,690,55),22,Paper)
		return
	var letter: Dictionary = letters[notes[index]]
	front.words(letter.subject,Rect2(137,136,670,39),24,Gold)
	home.text_page([letter.text],Rect2(143,198,662,230),19,Paper)
	if notes[index] == "asylum_stay" and night.get("stage","") == "letter":
		var visit: Button = front.action("VISIT THE ASYLUM",Rect2(361,482,238,37),advance_asylum_night.bind(home,"offer"),true)
		visit.disabled = not Ladder.can_prepare(home.game)
		if visit.disabled: visit.tooltip_text = "Finish your saved match before visiting the Asylum."
		if not message.is_empty(): front.words(message,Rect2(143,438,662,30),16,Paper)
	if index>0: front.action("EARLIER LETTER",Rect2(143,482,170,37),post.bind(home,index-1))
	if index+1<notes.size(): front.action("LATER LETTER",Rect2(643,482,170,37),post.bind(home,index+1))

static func collection(home, category := "Keepsakes", message := "") -> void:
	var game = home.game
	var front = home.front
	var run := Ladder.book(game)
	home.canvas("home_ladder_collection",home.ROOM)
	front.ui.set_meta("menu_back",home.room)
	HUD.plate(front.ui,Rect2(54,31,852,536))
	front.words("COLLECTION",Rect2(78,49,580,41),28,Gold).name = "FolioTitle"
	var wallet: Label = front.words("Wallet · %d credits" % game.credits_available(),Rect2(402,51,284,38),18,Gold)
	wallet.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	wallet.name = "CollectionBalance"
	var leave: Button = front.action("APARTMENT",Rect2(707,51,174,38),home.room,HUD.ActionStyle.QUIET)
	HUD.rule(front.ui,Rect2(78,102,803,1))

	HUD.plate(front.ui,Rect2(78,118,264,420),Dark,HUD.BRONZE)
	front.words("LOCKBOXES",Rect2(94,127,232,33),19,Gold,true)
	var unopened: Array = run.boxes
	front.picture(Collectibles.texture(front.art,"loot_closed"),Rect2(108,163,65,57))
	front.words("%d unopened" % unopened.size(),Rect2(181,174,136,33),16,Paper).name = "OwnedLockboxes"
	if unopened.is_empty():
		front.words("No lockboxes to open.",Rect2(95,237,232,33),16,Paper,true)
	else:
		var rows: VBoxContainer = home.conversation_choices(Rect2(94,222,232,209))
		rows.name = "OwnedBoxTypes"
		rows.add_theme_constant_override("separation",3)
		collection_boxes(home,rows,unopened,category)
	if not run.last_box.is_empty():
		front.words("LAST OPENED",Rect2(94,435,232,24),14,Gold)
		collection_last_opened(front,game,run.last_box)

	var selected: Button = leave
	var x := 359
	for section: String in ["Keepsakes","Attire","Decks"]:
		var tab: Button = front.action(section.to_upper(),Rect2(x,119,167,37),collection.bind(home,section),
			HUD.ActionStyle.PRIMARY if section == category else HUD.ActionStyle.QUIET)
		if section == category: selected = tab
		tab.name = "Owned_"+section
		x += 177
	var entries := collection_entries(home,category)
	var list: VBoxContainer = home.conversation_choices(Rect2(359,168,522,307))
	list.name = "OwnedEntries"
	list.add_theme_constant_override("separation",6)
	if entries.is_empty():
		front.words("No keepsakes collected yet.",Rect2(368,173,504,38),17,Paper)
	for entry in entries:
		collection_entry(list,entry)
	if not message.is_empty(): front.words(message,Rect2(360,488,326,45),15,Paper)
	front.action("LOADOUT",Rect2(707,490,174,43),loadout.bind(home,collection.bind(home,category)))
	selected.grab_focus()

static func collection_last_opened(front, game, prize: Dictionary) -> void:
	if prize.type == "credits" and prize.has("tier"):
		var art: Texture2D = load("res://assets/art/lockbox_cash/%s.png" % prize.tier)
		var picture: TextureRect = front.picture(art,Rect2(95,460,58,60))
		picture.name = "LastOpenedArt"
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var ink := Ladder.box_colour(prize.tier)
		var name: Label = front.words(prize.name,Rect2(160,459,165,37),17,ink)
		name.name = "LastOpened"
		HUD.fit_label(name)
		var receipt: Label = front.words("+%d credits" % int(prize.credits),Rect2(160,498,165,24),15,Paper)
		receipt.name = "LastOpenedCash"
		Collectibles.hover(picture,"%s · %d credits added to your wallet" % [prize.name,int(prize.credits)])
		return
	var item: Dictionary = game.loot.item(prize.get("key","")) if prize.type == "item" else {}
	var name: String = item.get("name",prize.name)
	var ink: Color = ItemNames.colour(name,Paper) if item.is_empty() else Collectibles.COLOURS[int(item.tier)]
	var latest: Label = front.words(name,Rect2(94,461,232,60),17,ink)
	latest.name = "LastOpened"
	Collectibles.hover(latest,ItemNames.tooltip(name,game) if item.is_empty() else Collectibles.tooltip(item,"",true))

static func collection_boxes(home, rows: VBoxContainer, unopened: Array, category: String) -> void:
	for tier: String in Ladder.BOX_TIERS:
		var matching := unopened.filter(func(box): return box.tier == tier)
		if matching.is_empty(): continue
		var box: Dictionary = matching[0]
		var label := "%s · %d" % [tier.capitalize(),matching.size()]
		var open: Button = home.conversation_reply(rows,label,open_box.bind(home,int(box.id),category))
		open.name = "Open_"+tier
		open.accessibility_name = "Open "+label
		open.disabled = not Ladder.can_prepare(home.game)
		var detail := box_description(tier).replace("\n"," · ")
		var ink := Ladder.box_colour(tier)
		var frames := HUD.button_frames(HUD.WALNUT,ink.darkened(.28))
		for style in frames: open.add_theme_stylebox_override(style,frames[style])
		open.add_theme_color_override("font_color",ink)
		open.add_theme_color_override("font_hover_color",ink.lightened(.20))
		open.add_theme_color_override("font_focus_color",ink)
		open.add_theme_color_override("font_disabled_color",ink.darkened(.3))
		open.tooltip_text = detail

static func box_description(tier: String) -> String:
	var cash := "%d credits · 2 in 3" % int(Ladder.cash_prize(tier).credits)
	var prize := "Attire or keepsake" if tier == "standard" else "%s+ keepsake" % Collectibles.NAMES[Ladder.BOX_TIERS[tier]]
	if tier == "legendary": prize = "Orange keepsake"
	return cash+"\n"+prize

static func collection_entries(home, category: String) -> Array:
	var game = home.game
	var front = home.front
	var entries: Array = []
	match category:
		"Attire":
			for index in game.Wardrobe.CLOTHES.size():
				if not game.Wardrobe.owned(game,index): continue
				var tip: String = game.Wardrobe.use_tooltip(game,index)
				var detail := ("Wearing · " if int(game.apartment().outfit) == index else "")+tip.get_slice("\n",1)
				entries.append({"name":game.Wardrobe.name_for(game,index),"detail":detail,
					"art":home.wardrobe_art(index),"tip":tip})
		"Decks":
			for deck: Dictionary in game.unlocked_decks():
				var current: bool = game.profile.active == deck.id
				entries.append({"name":deck.name,"detail":"Active deck" if current else "Deck","art":front.playing_cards.back(deck.id),
					"tip":str(deck.name)+" · "+str(deck.plan)})
			for id: String in game.profile.get("festival_legendaries",{}):
				if not Festivals.catalogue().has(id): continue
				var event: Dictionary = Festivals.catalogue()[id]
				var current: bool = game.profile.get("festival_card_back","") == id
				entries.append({"name":event.legendary,"detail":"Active card back" if current else "Festival card back",
					"art":Festivals.artwork(id,"legendary"),"tip":str(event.legendary)+" · "+str(event.name)})
		_:
			var account := Collectibles.account(game.profile)
			for id: String in account.owned:
				var item: Dictionary = game.loot.item(id)
				if item.is_empty(): continue
				var copies := int(account.owned[id])
				var label: String = "Legendary · Engraved piece" if item.kind == "fragment" else \
					Collectibles.rarity_name(item)+" · "+("Equipped" if account.equipped == id else "Owned")
				if copies > 1: label += " · ×%d" % copies
				if item.kind in ["capture","card","tactic","style","pet","companion","fishing_rod"]:
					label += " · "+Collectibles.effect_text(item,true)
				if item.kind == "tide_egg": label += " · Turning Tide"
				entries.append({"name":item.name,"detail":label,"ink":Collectibles.COLOURS[item.tier],
					"art":Collectibles.icon(front.art,item),"tip":Collectibles.tooltip(item,"",true)})
			entries.sort_custom(func(a,b): return str(a.name).naturalnocasecmp_to(b.name) < 0)
	return entries

static func collection_entry(list: VBoxContainer, entry: Dictionary) -> void:
	var panel := PanelContainer.new()
	panel.clip_contents = true
	panel.add_theme_stylebox_override("panel",HUD.inset(HUD.WALNUT,HUD.BRONZE,Vector2(10,6)))
	list.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",11)
	panel.add_child(row)
	var icon := TextureRect.new()
	icon.texture = entry.get("art")
	icon.material = entry.get("art_material")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(49,42)
	row.add_child(icon)
	var copy := VBoxContainer.new()
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(copy)
	var heading := Label.new()
	heading.text = entry.name
	heading.add_theme_font_size_override("font_size",FrontSettings.reading_size(19))
	heading.add_theme_color_override("font_color",entry.get("ink",ItemNames.colour(entry.name,Paper)))
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(heading)
	var detail := Label.new()
	detail.text = entry.detail
	detail.add_theme_color_override("font_color",HUD.QUIET_INK)
	detail.add_theme_font_size_override("font_size",FrontSettings.reading_size(15))
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	copy.add_child(detail)
	if not str(entry.tip).is_empty():
		Collectibles.hover(heading,entry.tip)
		Collectibles.hover(icon,entry.tip)
		Collectibles.hover(detail,entry.tip)

static func shop(home, message := "") -> void:
	var game = home.game
	var front = home.front
	var balance: int = game.credits_available()
	home.canvas("home_ladder_shop",home.ROOM)
	front.ui.set_meta("menu_back",home.room)
	HUD.plate(front.ui,Rect2(54,31,852,536))
	front.words("SHOP",Rect2(78,49,580,41),28,Gold).name = "FolioTitle"
	var next_page: Button = front.action("FISHING  ›",Rect2(518,51,174,38),fishing_shop.bind(home),HUD.ActionStyle.QUIET)
	next_page.name = "FishingShopNext"
	next_page.accessibility_name = "Next page, Fishing Shop"
	next_page.tooltip_text = "Browse fishing attire and rods."
	var leave: Button = front.action("APARTMENT",Rect2(707,51,174,38),home.room,HUD.ActionStyle.QUIET)
	front.words("Wallet · %d credits" % balance,Rect2(78,102,378,29),18,Gold).name = "ShopBalance"
	var fee := Ladder.fee_due(game)
	if fee > 0:
		front.words("Next membership · %d credits" % fee,Rect2(496,102,385,29),17,Paper)
	HUD.rule(front.ui,Rect2(78,145,803,1))
	var gap := 10.0
	var width := (803.0-gap*(Ladder.BOX_TIERS.size()-1))/Ladder.BOX_TIERS.size()
	var x := 78.0
	for tier: String in Ladder.BOX_TIERS:
		var price := int(Ladder.prices()[tier])
		var ink := Ladder.box_colour(tier)
		var sold_out := not Ladder.box_in_stock(game,tier)
		HUD.plate(front.ui,Rect2(x,162,width,303),Dark,ink.darkened(.28))
		front.words(tier.capitalize(),Rect2(x+7,176,width-14,32),20,ink,true)
		front.words("Lockbox",Rect2(x+7,208,width-14,22),15,Paper,true)
		front.picture(Collectibles.texture(front.art,"loot_closed"),Rect2(x+(width-113)/2,239,113,109))
		front.words(box_description(tier),Rect2(x+7,350,width-14,54),14,Paper,true)
		var buy: Button = front.action("SOLD OUT" if sold_out else "BUY · %d CR" % price,Rect2(x+9,414,width-18,36),
			buy_box.bind(home,tier),HUD.ActionStyle.PRIMARY)
		buy.name = "Buy_"+tier
		buy.accessibility_name = "Buy "+tier+" lockbox for %d credits" % price
		buy.disabled = sold_out or balance < price or not Ladder.can_prepare(game)
		if sold_out:
			buy.tooltip_text = "All eligible rewards are owned or reserved in unopened lockboxes."
		elif balance < price:
			buy.tooltip_text = "%d more credits needed." % (price-balance)
		else:
			var remaining := balance-price
			buy.tooltip_text = "%d credits left after purchase." % remaining
			if remaining < fee:
				buy.tooltip_text += "\nYou’ll need %d more for your next membership." % (fee-remaining)
		x += width+gap
	if message.is_empty(): message = "Purchased lockboxes are delivered to Collection."
	front.words(message,Rect2(78,490,536,43),17,Paper).name = "ShopStatus"
	front.action("VIEW COLLECTION",Rect2(641,491,240,41),collection.bind(home))
	leave.grab_focus()

static func buy_box(home,tier: String) -> void:
	var error := Ladder.buy_box(home.game,tier)
	shop(home,tier.capitalize()+" lockbox added to Collection." if error == OK else "The purchase couldn’t be completed.")

static func fishing_shop(home, message := "", focus := "") -> void:
	var front = home.front
	var game = home.game
	home.canvas("home_ladder_fishing_shop",home.ROOM)
	front.ui.set_meta("menu_back",shop.bind(home))
	HUD.plate(front.ui,Rect2(54,31,852,536))
	front.words("FISHING SHOP",Rect2(78,49,420,41),28,Gold).name = "FolioTitle"
	var previous: Button = front.action("‹  LOCKBOXES",Rect2(518,51,174,38),shop.bind(home),HUD.ActionStyle.QUIET)
	previous.name = "FishingShopBack"
	previous.accessibility_name = "Previous page, lockbox shop"
	previous.tooltip_text = "Return to the lockbox shop."
	front.action("APARTMENT",Rect2(707,51,174,38),home.room,HUD.ActionStyle.QUIET)
	front.words("Wallet · %d credits" % game.credits_available(),Rect2(78,102,355,29),18,Gold).name = "FishingShopBalance"
	var fee := Ladder.fee_due(game)
	if fee > 0:
		front.words("Next membership · %d credits" % fee,Rect2(496,102,385,29),17,Paper)
	HUD.rule(front.ui,Rect2(78,142,803,1))
	for tier in FishingGear.SETS.size():
		fishing_shop_set(home,tier,Vector2(78+(tier%2)*407,150+floori(tier/2.0)*117))
	var note := "Equip your attire and rod in Loadout." if message.is_empty() else message
	var status: Label = front.words(note,Rect2(78,512,535,38),17,Paper)
	status.name = "FishingShopStatus"
	HUD.fit_label(status)
	front.action("VIEW COLLECTION",Rect2(641,510,240,39),collection.bind(home))
	var selection: Button = front.ui.get_node_or_null(focus) if not focus.is_empty() else null
	if selection and not selection.disabled: selection.grab_focus()
	else: previous.grab_focus()

static func fishing_shop_set(home,tier: int,at: Vector2) -> void:
	var front = home.front
	var game = home.game
	var offer: Dictionary = FishingGear.SETS[tier]
	var tint: Color = Collectibles.COLOURS[tier]
	var title: String = FishingGear.RARITY_NAMES[tier]
	var unlocked := Ladder.fishing_gear_in_stock(game,tier)
	var unlock_hint := "Win the Scarlet Ring title."
	HUD.plate(front.ui,Rect2(at,Vector2(396,109)),Dark,tint.darkened(.28))
	front.words(title,Rect2(at+Vector2(10,4),Vector2(136,23)),17,tint)
	var pair_text := "Pair · +%d%% weight per rarity step" % int(offer.rarity_weight) if unlocked else unlock_hint
	var pair: Label = front.words(pair_text,
		Rect2(at+Vector2(151,4),Vector2(235,23)),14,Paper)
	HUD.fit_label(pair)
	Collectibles.hover(pair,FishingGear.pair_text(tier) if unlocked else unlock_hint)
	var outfit := FishingGear.FIRST_OUTFIT+tier
	var owned := Collectibles.account(game.profile)
	for is_rod: bool in [false,true]:
		var position := at+Vector2(9+int(is_rod)*193,29)
		var name: String = offer.rod_name if is_rod else game.Wardrobe.name_for(game,outfit)
		var price: int = int(offer.rod_cost if is_rod else offer.attire_cost)
		var purchased: bool = owned.owned.has(offer.rod_id) if is_rod else game.Wardrobe.owned(game,outfit)
		var tip := FishingGear.length_text(tier) if is_rod else FishingGear.wait_text(tier)
		var art: TextureRect = front.picture(FishingGear.artwork(tier,is_rod),Rect2(position,Vector2(48,67)))
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var heading: Label = front.words(name,Rect2(position+Vector2(52,0),Vector2(128,23)),15,tint)
		HUD.fit_label(heading)
		var perk: String = "+%d%% length roll" % int(offer.length_bonus) if is_rod else "−%d%% wait for bites" % int(offer.wait_reduction)
		front.words(perk,Rect2(position+Vector2(52,21),Vector2(128,19)),13,Paper)
		Collectibles.hover(art,name+"\n"+tip)
		Collectibles.hover(heading,name+"\n"+tip)
		var key := "BuyFishing%s%d" % ["Rod" if is_rod else "Attire",tier]
		var buy: Button = front.action("OWNED" if purchased else "BUY · %d CR" % price,
			Rect2(position+Vector2(52,42),Vector2(128,30)),buy_fishing_gear.bind(home,tier,is_rod,key),HUD.ActionStyle.PRIMARY)
		buy.name = key
		buy.accessibility_name = "%s %s" % ["Owned" if purchased else "Buy",name]
		buy.disabled = purchased or not unlocked or game.credits_available() < price or not Ladder.can_prepare(game)
		buy.tooltip_text = tip+"\n"+("In your Loadout." if purchased else "Costs %d credits." % price)
		if not purchased and not unlocked: buy.tooltip_text += "\n"+unlock_hint

static func buy_fishing_gear(home,tier: int,is_rod: bool,key: String) -> void:
	var game = home.game
	var error := Ladder.buy_fishing_gear(game,tier,is_rod)
	var offer: Dictionary = FishingGear.SETS[tier]
	var name: String = offer.rod_name if is_rod else game.Wardrobe.name_for(game,FishingGear.FIRST_OUTFIT+tier)
	var partner := "BuyFishing%s%d" % ["Attire" if is_rod else "Rod",tier]
	fishing_shop(home,name+" added to Collection." if error == OK else "The purchase couldn’t be completed.",partner if error == OK else key)

static func open_box(home,id: int,category: String) -> void:
	var error := Ladder.open_box(home.game,id)
	var message := "The lockbox couldn’t be opened."
	if error == OK:
		var prize: Dictionary = Ladder.book(home.game).last_box
		message = "" if prize.type == "credits" else "Prize added to Collection."
	var resume := collection.bind(home,category,message)
	if error != OK or not TideView.interrupt(home,resume): resume.call()

static func loadout(home, back := Callable(), setting: Texture2D = null, focus := "Deck", message := "", extra := false) -> void:
	var game = home.game
	var front = home.front
	var locked := not Ladder.can_prepare(game)
	home.canvas("home_ladder_loadout",setting if setting else home.ROOM)
	var go_back: Callable = back if back.is_valid() else home.room
	front.ui.set_meta("menu_back",go_back)
	HUD.plate(front.ui,Rect2(54,31,852,536))
	front.words("LOADOUT",Rect2(78,49,580,41),28,Gold).name = "FolioTitle"
	var destination := "VENUE" if setting else "COLLECTION" if back.is_valid() else "APARTMENT"
	var leave: Button = front.action(destination,Rect2(707,51,174,38),go_back,HUD.ActionStyle.QUIET)
	HUD.rule(front.ui,Rect2(78,102,803,1))
	var redraw := func(key: String, saved: bool):
		loadout(home,back,setting,key,"Loadout saved." if saved else "Couldn’t save the change. Try again.",extra)
	var wallet: Dictionary = game.progress(game.profile.active)
	var ledger: Dictionary = game.Changes.ledger(wallet)
	var modified: int = wallet.equipped.size()
	var fixed := not Ladder.fixed_deck(game).is_empty()
	var standard_ink := Collectibles.COLOURS[1]

	var decks: Array = game.unlocked_decks().map(func(deck):
		var ink := ItemNames.colour(deck.name+" deck",standard_ink,game)
		if fixed:
			return {"id":deck.id,"name":deck.name,"ink":ink,"detail":"Fixed deck for The Unmarked Deck challenge. Card upgrades are disabled."}
		return {"id":deck.id,"name":deck.name,"ink":ink,
			"detail":"%d upgrade points · %d modified %s" % [ledger.points,modified,"card" if modified == 1 else "cards"] if deck.id == game.profile.active else "Switch to this deck and its saved card upgrades."})
	var deck_picker := loadout_picker(front,"Deck",Vector2(78,115),decks,game.profile.active,locked,
		func(id): return Ladder.select_deck(game,id) == OK,redraw)
	var wardrobe: Array = []
	for i in game.Wardrobe.CLOTHES.size():
		if not game.Wardrobe.owned(game,i): continue
		var tip: String = game.Wardrobe.use_tooltip(game,i)
		var name: String = game.Wardrobe.name_for(game,i)
		wardrobe.append({"id":i,"name":name,"ink":ItemNames.colour(name,standard_ink,game),
			"tip":tip,"detail":tip.get_slice("\n",1)})
	var outfit: int = game.apartment().outfit
	var outfit_picker := loadout_picker(front,"Wardrobe",Vector2(78,213),wardrobe,outfit,locked,
		func(id): return Ladder.select_outfit(game,id) == OK,redraw)
	loadout_preview(front,"Outfit",Rect2(438,118,218,378),home.wardrobe_art(outfit),outfit_picker.tooltip_text)

	var owned := Collectibles.account(game.profile)
	var options: Array = [{"id":"","name":"No keepsake","detail":"Choose a keepsake to take to the table."}]
	var signature := Ladder.deck_keepsake(game,game.profile.active)
	if not signature.is_empty():
		options[0] = {"id":"","name":signature.name,"detail":signature.text,
			"summary":"Deck keepsake · Find or capture its marked card to use it."}
	var prizes: Array = []
	for id: String in owned.owned:
		var item: Dictionary = game.loot.item(id)
		if item.is_empty() or item.kind == "fragment": continue
		var detail := Collectibles.effect_text(item,true)
		var summary := "Swap a non-ace in your hand for an undealt ace once per deal." if item.kind == "ace" else detail
		if item.kind == "tide_egg":
			summary = "Once per deal · +%d Cassino points and ×%d campaign score on your next capture." % [item.cassino_points,item.campaign_factor]
		prizes.append({"id":id,"name":item.name,"detail":detail,"summary":summary,
			"tip":Collectibles.tooltip(item,"",true),"ink":Collectibles.COLOURS[item.tier]})

	prizes.sort_custom(func(a,b): return str(a.name).naturalnocasecmp_to(b.name) < 0)
	options.append_array(prizes)
	var item: Dictionary = game.loot.item(owned.equipped)
	var keepsake_art: Texture2D = Collectibles.icon(front.art,item) if not item.is_empty() else null
	if owned.equipped.is_empty() and not signature.is_empty():
		keepsake_art = Collectibles.texture(front.art,"deal_"+game.profile.active)
	var picker := loadout_picker(front,"Keepsake",Vector2(78,311),options,owned.equipped,locked,
		func(id): return Ladder.select_keepsake(game,id) == OK,redraw)
	if FishingGear.bonuses(game).set_tier >= 0:
		for control: Control in [outfit_picker,picker]: control.tooltip_text += "\n\nMatching fishing pair equipped."
	var match_data := Ladder.upcoming(game,extra)
	var order := Ladder.bar_order(game,match_data) if not match_data.is_empty() else ""
	var theme := Ladder.Sets.summary(game.profile.active,outfit,owned.equipped,order)
	if not theme.is_empty():
		for control: Control in [deck_picker,outfit_picker,picker]:
			control.tooltip_text += "\n\n"+theme
	loadout_preview(front,"Keepsake",Rect2(668,118,213,183),keepsake_art,picker.tooltip_text)

	var won: Dictionary = game.profile.get("festival_legendaries",{})
	var backs: Array = [{"id":"","name":"Standard deck back","ink":standard_ink,"detail":""}]
	for id: String in won:
		if not Festivals.catalogue().has(id): continue
		var name: String = Festivals.catalogue()[id].legendary
		backs.append({"id":id,"name":name,"ink":ItemNames.colour(name,standard_ink,game),"detail":""})
	var active_back: String = game.profile.get("festival_card_back","")
	if not won.has(active_back): active_back = ""
	var back_picker := loadout_picker(front,"CardBack",Vector2(78,409),backs,active_back,locked,
		func(id): return Ladder.select_card_back(game,id) == OK,redraw)
	var card_art: Texture2D = front.playing_cards.equipped_back(game,game.profile.active,active_back)
	loadout_preview(front,"CardBack",Rect2(668,313,213,183),card_art,back_picker.tooltip_text)
	HUD.rule(front.ui,Rect2(78,515,803,1))
	var notice := "Finish the saved match before changing your loadout." if locked else message
	if not notice.is_empty(): front.words(notice,Rect2(552,520,329,42),15,Paper)
	var approaching_tide := not setting and not extra and Ladder.TideRoute.can_visit(game) \
		and not Ladder.TideRoute.book(game).has("ending")
	var upcoming := Ladder.TideRoute.fixture(game) if approaching_tide else Ladder.upcoming(game,extra)
	if not upcoming.is_empty():
		var venue := Ladder.venue_for(game,upcoming)
		var aim := Ladder.focus_line(upcoming)
		if approaching_tide: aim = "Royal Cassino · Win by two points"
		elif aim.is_empty(): aim = Ladder.advancement_text(upcoming)
		var prep: Label = front.words(venue.name+" · "+aim,Rect2(78,520,462,42),15,Gold)
		prep.name = "LoadoutFixture"
		prep.mouse_filter = Control.MOUSE_FILTER_PASS
		prep.tooltip_text = Ladder.equipment_preparation(game,upcoming)
	var focused: Control = front.ui.get_node_or_null(focus)
	if focused is Button and focused.disabled: focused = null
	if focused: focused.grab_focus()
	else: leave.grab_focus()

static func loadout_picker(front, key: String, at: Vector2, options: Array, selected: Variant, locked: bool,
		apply: Callable, redraw: Callable) -> OptionButton:
	var title: String = "Card back" if key == "CardBack" else key
	front.words(title,Rect2(at,Vector2(342,25)),17,Gold)
	var index := maxi(0,options.find_custom(func(option): return option.id == selected))
	var picker: OptionButton = front.choice(options.map(func(option): return option.name),Rect2(at+Vector2(0,25),Vector2(342,35)),index)
	picker.name = key
	picker.accessibility_name = title
	picker.fit_to_longest_item = false
	picker.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	picker.disabled = locked or options.size() == 1
	var current: Dictionary = options[index]
	picker.tooltip_text = current.get("tip",current.name+("\n"+current.detail if not current.detail.is_empty() else ""))
	if current.has("ink"):
		for state: String in ["font_color","font_focus_color","font_hover_color","font_pressed_color","font_hover_pressed_color"]:
			picker.add_theme_color_override(state,current.ink)
		picker.add_theme_color_override("font_disabled_color",current.ink.lerp(HUD.WALNUT,.17))
	var popup := picker.get_popup()
	# PopupMenu uses one text colour for every row. A tintable mark keeps each
	# option's rarity visible without replacing native navigation or search.
	var swatch := HUD.glyph(["  #  "," ### ","#####"," ### ","  #  "],Color.WHITE)
	for row in options.size():
		var option: Dictionary = options[row]
		popup.set_item_tooltip(row,option.get("tip",option.name+"\n"+option.detail))
		if option.has("ink"):
			popup.set_item_icon(row,swatch)
			popup.set_item_icon_modulate(row,option.ink)
	if not current.detail.is_empty():
		var detail: Label = front.words(current.get("summary",current.detail),
			Rect2(at+Vector2(0,64),Vector2(342,41)),15,Paper)
		detail.name = key+"Detail"
		detail.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		detail.add_theme_constant_override("line_spacing",2)
		detail.max_lines_visible = 2
	picker.item_selected.connect(func(chosen):
		if chosen != index: redraw.call(key,apply.call(options[chosen].id)))
	return picker

static func loadout_preview(front, key: String, area: Rect2, art: Texture2D, tip: String) -> void:
	HUD.plate(front.ui,area,Color("#332632"),HUD.BRONZE)
	front.words("CARD BACK" if key == "CardBack" else key.to_upper(),
		Rect2(area.position+Vector2(12,8),Vector2(area.size.x-24,26)),14,Gold,true)
	var frame := Rect2(area.position+Vector2(16,41),area.size-Vector2(32,55))
	if art:
		var preview: TextureRect = front.picture(art,frame)
		preview.name = key+"Preview"
		Collectibles.hover(preview,tip)
	else:
		front.words("No keepsake equipped",frame,15,HUD.QUIET_INK,true)

static func show_title_upgrade(home, message := "") -> void:
	var game = home.game
	var front = home.front
	var award := Ladder.title_upgrade(game)
	var venue: Dictionary = Ladder.ASYLUM_SITE if award.site == "asylum" else game.venue_at(award.level)
	home.canvas("home_ladder_upgrade",backdrop_for(game,venue))
	front.ui.set_meta("menu_back",front.apartment_pause)
	front.block(Rect2(81,47,798,505),Dark,Gold)
	front.words("TITLE UPGRADES",Rect2(105,64,743,41),29,Gold)
	var deck: Dictionary = game.color(award.deck)
	var wallet: Dictionary = game.progress(award.deck)
	var ledger: Dictionary = game.Changes.ledger(wallet)
	front.words("%s  ·  %s deck  ·  %d Cassino points" % [award.venue,deck.name,ledger.points],Rect2(105,109,743,30),18,Paper)
	var next := Ladder.next_fixture(game)
	var preview := "Permanent changes follow this deck into its next deal."
	if not Ladder.complete(game):
		var next_venue := Ladder.venue_for(game,next)
		preview = "Next · %s · %s · %s" % [next_venue.name,fixture_title(next),Ladder.advancement_text(next)]
	front.words(preview,Rect2(105,147,743,38),16,Paper)
	var offer := Ladder.title_offer(game)
	if not offer.is_empty():
		for i in offer.choices.size():
			var pick: Dictionary = offer.choices[i]
			var variant: Dictionary = deck.variants[pick.id]
			var x: int = 105 + 381*i
			front.block(Rect2(x,194,362,238),Dark,Gold)
			var rank := int(pick.slot.substr(1))
			var suit: String = pick.slot.left(1)
			var face: String = game.Rules.RANKS[rank]+suit
			var card: TextureRect = front.picture(front.playing_cards.face(award.deck,{"rank":rank,"suit":suit}),Rect2(x+12,206,64,88))
			front.words(pick.kind+" "+face,Rect2(x+87,210,263,31),19,Gold)
			front.words(variant.name,Rect2(x+87,245,263,49),18,Paper)
			var detail: String = variant.text
			if pick.kind == "Replace":
				detail = "Replaces "+str(deck.variants[wallet.equipped[pick.slot]].name)+". "+detail
			elif pick.kind == "Transmute":
				detail = "Moves the ability from "+game.Rules.RANKS[int(pick.from.substr(1))]+pick.from.left(1)+". "+detail
			home.text_page([detail],Rect2(x+12,303,338,77),15,Paper)
			var tip: String = str(variant.name)+"\n"+detail
			tip += "\nApplies only when its card is in your scoring capture. The change is permanent."
			Collectibles.hover(card,tip)
			var apply: Button = front.action("APPLY · %d PTS" % pick.cost,Rect2(x+12,386,338,36),func():
				var saved: bool = game.Changes.apply(game,offer.number,i)
				show_title_upgrade(home,"Card upgrade saved." if saved else "Couldn’t save the card upgrade."),true)
			apply.disabled = ledger.points < pick.cost
			apply.tooltip_text = tip
	elif Ladder.can_transmute_at_title(game):
		var transmute: Button = front.action("TRANSMUTE A CARD",Rect2(105,219,285,39),func():
			var saved := Ladder.open_title_transmutation(game) == OK
			show_title_upgrade(home,"" if saved else "No transmutation could be offered."))
		transmute.tooltip_text = "Use an earned transmutation to move an existing ability to another card."
	elif message.is_empty():
		front.words("No card offer remaining.",Rect2(105,219,743,38),17,Paper)
	polish_at_title(home,wallet,ledger)
	if not message.is_empty(): front.words(message,Rect2(105,500,472,34),16,Paper)
	var finish := DialogueActions.text_button(front,"CONTINUE" if offer.is_empty() else "PASS & CONTINUE",Rect2(622,494,226,38),func():
		if Ladder.finish_upgrades(game) == OK: room(home)
		else: show_title_upgrade(home,"Couldn’t save. Try again."),HUD.ActionStyle.PLAY if offer.is_empty() else HUD.ActionStyle.STANDARD,true)
	if not offer.is_empty(): finish.tooltip_text = "Leave and pass on the remaining card offer."
	finish.grab_focus()

static func polish_at_title(home, wallet: Dictionary, ledger: Dictionary) -> void:
	if wallet.equipped.is_empty(): return
	var game = home.game
	var front = home.front
	var slots: Array = wallet.equipped.keys()
	front.words("Polish a card",Rect2(105,443,183,39),17,Gold)
	var faces := slots.map(func(slot): return game.Rules.RANKS[int(slot.substr(1))]+slot.left(1))
	var slot_picker: OptionButton = front.choice(faces,Rect2(292,443,145,39),0)
	slot_picker.name = "PolishCard"
	slot_picker.accessibility_name = "Choose a card to polish"
	var polish: Button = front.action("POLISH",Rect2(452,443,202,39),func():
		var slot: String = slots[slot_picker.selected]
		var tier: int = ledger.tiers.get(wallet.equipped[slot],0)
		var saved: bool = game.Changes.polish(game,slot,tier)
		show_title_upgrade(home,"Polish saved." if saved else "Couldn’t save the polish."))
	var refresh := func():
		var tier: int = ledger.tiers.get(wallet.equipped[slots[slot_picker.selected]],0)
		var costs: Array = game.Changes.TIER_COSTS
		polish.disabled = tier >= costs.size() or ledger.points < costs[tier]
		polish.text = "MAX TIER" if tier >= costs.size() else "POLISH · %d PTS" % costs[tier]
		polish.tooltip_text = "Add one base point when this card scores."
	slot_picker.item_selected.connect(func(_i): refresh.call())
	refresh.call()

static func slots(front) -> void:
	front.sheet("ladder_slots","CASSINO CAREERS",front.main_menu)
	for slot in range(1,4):
		var game = front.ladder_game(slot)
		var caption := "New career" if not Ladder.active(game) else "%s · %d of %d titles" % [game.persona_name(),Ladder.book(game).titles.size(),Ladder.title_count()]
		var occupied: bool = Ladder.active(game)
		var retire: bool = occupied and not front.account_id.is_empty()
		var y := 158+(slot-1)*95
		var button: Button = front.action("Slot %d · %s" % [slot,caption],Rect2(137,y,540 if retire else 678,56),front.open_ladder.bind(slot))
		button.tooltip_text = caption
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if retire: front.action("RETIRE",Rect2(691,y,124,56),retire_career.bind(front,slot),HUD.ActionStyle.QUIET)
	var unlocked := Ladder.challenges_unlocked(front.current_ladder_game())
	var challenges: Button = front.action("DECK CHALLENGES",Rect2(137,443,678,42),deck_challenges.bind(front))
	challenges.disabled = not unlocked
	challenges.tooltip_text = "Play the entire ladder with a fixed, unmodified deck." if unlocked else "Win the final campaign title to unlock deck challenges."
	if not unlocked:
		front.words("Win the final campaign title to unlock deck challenges.",Rect2(139,490,674,29),16,Paper)

static func retire_career(front, slot: int) -> void:
	var game: CassinoCampaign = front.ladder_game(slot)
	front.sheet("career_retire","RETIRE CAREER?",slots.bind(front))
	front.words("This clears career slot %d, including its inventory and story choices. Your profile keeps its earned discoveries, achievements and deck unlocks." % slot,Rect2(140,146,667,100),20)
	var feedback: Label = front.words("",Rect2(140,252,671,49),17,Paper)
	front.action("KEEP CAREER",Rect2(140,353,258,44),slots.bind(front),true).grab_focus()
	front.action("RETIRE CAREER",Rect2(557,353,258,44),func():
		if game.honours.sync_career_account(game,game.profile) != OK:
			feedback.text = "Could not save your profile records. The career is still in this slot."
			return
		if DirAccess.remove_absolute(game.save_path) != OK:
			feedback.text = "Could not clear the career slot."
			return
		if FileAccess.file_exists(game.save_path+".turn"): DirAccess.remove_absolute(game.save_path+".turn")
		slots(front))

static func deck_challenges(front) -> void:
	var game = front.current_ladder_game()
	var clears := Ladder.unmodified_clears(game)
	var decks := Ladder.deck_catalogue(game)
	front.sheet("ladder_challenges","DECK CHALLENGES",slots.bind(front))
	front.words("%d / %d cleared · Win every title with the same deck. Card upgrades are disabled." % [
		clears.size(),decks.size()],Rect2(137,106,682,39),17,Paper)
	for index in decks.size():
		var deck: Dictionary = decks[index]
		var id: String = deck.id
		var run := Ladder.saved_run(game,game.account_path(Ladder.challenge_path(id)))
		var unlocked := Ladder.challenge_deck_unlocked(game,id)
		var status := "Cleared unmodified" if clears.has(id) else "Ready" if unlocked else "Locked"
		if unlocked and not run.is_empty() and not clears.has(id):
			status = "%d of %d titles" % [run.titles.size(),Ladder.title_count()]
		var at := Vector2(137+343*(index%2),147+65*floori(index/2.0))
		var button: Button = front.action("",Rect2(at,Vector2(330,63)),front.open_ladder_challenge.bind(id))
		button.accessibility_name = "%s · %s" % [deck.name,status]
		button.disabled = not unlocked
		if unlocked:
			button.tooltip_text = "Begin with the %s deck." % deck.name if run.is_empty() else "Resume the %s deck career." % deck.name
		front.picture(front.playing_cards.back(id),Rect2(at+Vector2(14,9),Vector2(34,45))).mouse_filter = Control.MOUSE_FILTER_IGNORE
		front.words(deck.name,Rect2(at+Vector2(62,6),Vector2(254,26)),19,Gold).mouse_filter = Control.MOUSE_FILTER_IGNORE
		front.words(status,Rect2(at+Vector2(62,31),Vector2(254,25)),16,Paper).mouse_filter = Control.MOUSE_FILTER_IGNORE
		if index == 0: button.grab_focus()

static func register(front, game, message := "", deck := "") -> void:
	var return_to := slots.bind(front) if deck.is_empty() else deck_challenges.bind(front)
	front.sheet("ladder_register","THE HARBOUR REGISTER",return_to)
	if not front.account_id.is_empty():
		var player: Dictionary = front.player_identity()
		front.player_portrait_preview(game.backstories.portrait(player),Rect2(145,154,123,123),player.accent)
		front.words(player.player_name,Rect2(297,154,500,56),27,Gold)
		front.words("Your first seat is at the Copper Cellar." if deck.is_empty() else "%s deck challenge · Card upgrades are disabled." % game.color(deck).name,
			Rect2(297,222,508,64),19,Paper)
		var note: Label = front.words(message,Rect2(137,331,682,54),18,Paper)
		front.action("BEGIN CAREER",Rect2(553,451,259,49),func():
			if Ladder.create(game,player.player_name,player.registry_portrait,player.accent,deck) != OK:
				note.text = "Could not save this career."
			elif deck.is_empty(): front.show_home(game)
			else: front.open_ladder_challenge(deck),true).grab_focus()
		return
	front.words("Name on the score sheet",Rect2(138,126,672,42),20,Gold)
	var name := LineEdit.new()
	name.placeholder_text = "Your name"
	name.max_length = 32
	name.position = Vector2(138,177)
	name.size = Vector2(674,47)
	front.ui.add_child(name)
	name.grab_focus()
	var portraits: Array = []
	portraits.append_array(game.backstories.AVATARS)
	if portraits.is_empty(): portraits = ["Harbour player"]
	var picture: OptionButton = front.choice(portraits,Rect2(138,249,320,44),0)
	var portrait: TextureRect = front.picture(game.backstories.portrait({"registry_portrait":0}),Rect2(684,313,104,104))
	picture.item_selected.connect(func(index): portrait.texture = game.backstories.portrait({"registry_portrait":index}))
	var accents: Array = ["Copper","Teal","Orange","Gold","Violet","Blue"]
	var accent: OptionButton = front.choice(accents,Rect2(479,249,333,44),0)
	var feedback: Label = front.words(message,Rect2(137,331,682,54),18,Paper)
	if not deck.is_empty():
		front.words("%s deck challenge · Card upgrades are disabled." % game.color(deck).name,Rect2(137,397,682,32),17,Gold)
	front.action("BEGIN CAREER",Rect2(553,451,259,49),func():
		if name.text.strip_edges().is_empty():
			feedback.text = "Enter the name you want on the score sheet."
			return
		if Ladder.create(game,name.text,picture.selected,accent.selected,deck) != OK:
			feedback.text = "Could not save this career."
		elif deck.is_empty():
			front.show_home(game)
		else:
			front.open_ladder_challenge(deck),true)

static func story_pending(home, continuation: Callable, message := "") -> void:
	var entry := Story.pending(home.game)
	if entry.is_empty():
		continuation.call()
		return
	var key: String = entry.id
	var venue := Ladder.ASYLUM_SITE if entry.site == "asylum" else Ladder.venue_named(home.game,entry.site)
	var backdrop := backdrop_for(home.game,venue)
	var finish := func(response := ""):
		if Story.finish(home.game,key,response) != OK:
			story_pending(home,continuation,"Couldn't save the conversation. Try again.")
		else: story_pending(home,continuation)
	if not message.is_empty():
		StoryView.choices(home,"","Cloverleaf",message,backdrop,[["TRY AGAIN",story_pending.bind(home,continuation)]])
		return
	var next: Callable = finish
	if key == "asylum/jeanette_won":
		next = func():
			var choices := []
			for answer in [["You could still tell her.","kind"],["She had a right to know.","critical"],["I'll remember what you told me.","neutral"]]:
				var respond := StoryView.scene.bind(home,Story.lines("asylum/jeanette_"+answer[1]),backdrop,finish.bind(answer[1]))
				choices.append([answer[0],respond])
			StoryView.choices(home,"Jeanette Voerman","Jeanette Voerman","Pick whichever answer makes me sound least awful.",backdrop,choices)
	var rows: Array = entry.get("rows",Story.lines(key))
	if key == "asylum/jeanette_won": rows = rows.slice(0,-1)
	StoryView.scene(home,rows,backdrop,next,entry.context,key)

static func story_asylum_night(home, night: Dictionary, actor: String, message: String) -> void:
	var host: String = night.host
	var stage: String = night.stage
	var backdrop: Texture2D = load(home.game.Asylum.SUITE if stage in ["consent","waking"] else home.game.Asylum.PRIVATE)
	var leave := advance_asylum_night.bind(home,"farewell")
	match stage:
		"offer":
			var decide := func():
				StoryView.choices(home,actor,actor,"",backdrop,[
					["STAY THE NIGHT",advance_asylum_night.bind(home,"consent")],["GO HOME",leave]],message,"ladder_asylum_night")
			StoryView.scene(home,Story.lines("asylum/"+host+"_invite"),backdrop,decide,{}, "",0,"ladder_asylum_night")
		"consent":
			var warning: String = Story.lines("asylum/"+host+"_consent")[0][1]
			StoryView.choices(home,actor,actor,warning+"\n\n"+("I can turn you. It’s permanent, darling." if host == "jeanette" else "I can turn you into a vampire. It’s a permanent change."),
				backdrop,[["ACCEPT THE TURNING",advance_asylum_night.bind(home,"waking")],["GO HOME",leave]],message,"ladder_asylum_night")
		"waking":
			var rows := Story.lines("asylum/"+host+"_changed").duplicate()
			rows.append(["",home.game.Asylum.SWEEP_SIGHT])
			StoryView.scene(home,rows,backdrop,advance_asylum_night.bind(home,"accepted"),{},"",0,"ladder_asylum_night")
		"farewell":
			StoryView.scene(home,Story.lines("asylum/"+host+"_decline"),backdrop,advance_asylum_night.bind(home,"declined"),{},"",0,"ladder_asylum_night")
