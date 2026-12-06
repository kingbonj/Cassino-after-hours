extends RefCounted

const DialogueTopics = preload("res://scripts/dialogue_topics.gd")
const House = preload("res://scripts/asylum.gd")
const Indicators = preload("res://scripts/quest_indicators.gd")
const Lines = preload("res://scripts/asylum_dialogue.gd")
const FILM_ART := "res://assets/art/asylum_film/"
const Emphasis = preload("res://scripts/dialogue_emphasis.gd")
const Speech = Emphasis.Speech
const Rumours = preload("res://scripts/rumours.gd")
const Challenge = preload("res://scripts/challenge_offer.gd")
const HUD = preload("res://scripts/brass_hud.gd")
const GOLD := Color("#edc279")
const PAPER := Color("#f5e6c8")
const INK := Color("#141c28f4")
var owner_ref: WeakRef
var home:
	get: return owner_ref.get_ref()
var game: CassinoCampaign:
	get: return home.game
var front: Control:
	get: return home.front

func music() -> void:
	if front.current=="home_asylum_vacant":
		front.soundtrack.stop()
		return
	var selection: int = House.book(game).get("programme",posmod(int(game.apartment().night),3))
	var stream := load("res://assets/audio/%s.ogg" % Lines.TRACKS[selection]) as AudioStream
	if front.soundtrack.stream != stream:
		front.soundtrack.stop()
		front.soundtrack.stream = stream
	front.play_music()

func map_pin(notices: Array = []) -> void:
	var marker := TextureButton.new()
	marker.texture_normal = preload("res://assets/art/asylum_marker.png")
	marker.ignore_texture_size = true
	marker.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	marker.position = Vector2(447,173)
	marker.size = Vector2(86,65)
	marker.accessibility_name = "The Asylum"
	marker.set_meta("map_ground",Vector2(43,60))
	marker.set_meta("map_label_priority",2 if not notices.is_empty() else 0)
	var barred := House.barred(game) or House.hostility_bar(game)

	marker.texture_disabled = marker.texture_normal
	var booth := House.owner_absence(game)
	if House.owner_present(game):
		booth = "In the booth tonight: %s. %s" % [game.guests.cast[House.on_duty(game)].name,House.SHIFT_HOURS]
	marker.tooltip_text = game.Ninth.display(game,"The Asylum · Open every night. Private gallery by invitation.\n" + booth)
	if House.barred(game): marker.tooltip_text = "The Asylum · Entry barred by the owners."
	elif barred: marker.tooltip_text = "The owner on duty has refused you entry tonight."
	if barred: marker.material = preload("res://scripts/harbour_week.gd").closed_art
	marker.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	front.ui.add_child(marker)
	var sign := Label.new()
	sign.name = "MapCaption"
	sign.text = marker.accessibility_name
	sign.position = Vector2(-12,-20)
	sign.size = Vector2(110,22)
	sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sign.add_theme_font_size_override("font_size",16)
	sign.add_theme_color_override("font_color",PAPER)
	sign.add_theme_constant_override("outline_size",4)
	sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.add_child(sign)
	if barred: sign.modulate = Color("#b0b0b0")
	var highlight := func():
		var active := marker.has_focus() or marker.is_hovered() or is_same(front.ui.get_meta("map_selection",0),"The Asylum")
		marker.self_modulate = Color(1.3,1.22,1.1) if active and not barred else Color.WHITE
		sign.modulate = Color("#b0b0b0") if barred else GOLD if active else Color.WHITE
	for event in [marker.mouse_entered,marker.mouse_exited,marker.focus_entered,marker.focus_exited]:
		event.connect(highlight)
	home.connect_map_marker(marker,"The Asylum",home.nightclub,barred)
	home.mark_map_activity(marker,notices)

func floor_page() -> void:
	if House.barred(game) or House.hostility_bar(game):
		home.leave_nightclub()
		return
	if House.book(game).has("film"):
		film()
		return
	if House.invited(game) and not game.apartment().mail.has("asylum_gallery"):
		House.write(game,House.book(game).duplicate(true))
	home.canvas("home_asylum",load(House.CLUB))
	front.ui.set_meta("menu_back",home.leave_nightclub)
	home.activity_tip("asylum",Rect2(136,504,682,76))
	HUD.plate(front.ui,Rect2(25,27,300,71))
	front.words("THE ASYLUM",Rect2(39,28,273,43),25,GOLD)
	front.words("Supper, dancing & Cassino",Rect2(39,69,273,22),17,PAPER)
	front.action("WORLD MAP",Rect2(744,32,181,37),home.leave_nightclub).tooltip_text = "Leave the nightclub and return to the world map."
	var id := House.on_duty(game)
	if House.owner_present(game):
		var audience := {"symbol":"!","colour":Indicators.ROMANCE,"tip":"Private audience"} if House.decision_available(game,"accept") else {}
		home.people_here("AT THE BOOTH",[[game.guests.cast[id].name,talk,"",audience]],Vector2(575,315))
	else:
		var booth: Button = front.action("PROPRIETORS’ HOURS",Rect2(575,315,239,38),booth_hours)
		booth.tooltip_text = game.Ninth.display(game,House.owner_absence(game))
		booth.grab_focus()
	front.action("BANDSTAND",Rect2(571,236,155,35),band).tooltip_text = "Listen to the late set. The musicians can talk between numbers."
	front.action("AT THE RAIL",Rect2(181,389,160,35),rail).tooltip_text = "Catch up with the crowd between dances."
	front.action("PRIVATE GALLERY",Rect2(183,177,195,35),gallery).tooltip_text = "Show the porter your invitation." if House.invited(game) else "Admission by personal invitation."
	if House.partner(game):
		var ledger: Dictionary = House.book(game).get("proprietor_fixture",{})
		var caption := "PORTER · PURSE AGREEMENT" if ledger.is_empty() else "NORA’S FIXTURE" if ledger.beat<2 else "NORA’S RECEIPT"
		front.action(caption,Rect2(375,461,296,38),proprietor_fixture).tooltip_text=House.fixture_lead(game)
		front.action("OUR ROOMS",Rect2(703,91,170,35),home.room).tooltip_text = "Take the lift to the rooms you share with the Voermans."

func booth_hours() -> void:
	page("booth_hours","The owners’ booth",House.owner_absence(game),[["Back to the dance floor.",floor_page]])

# Use the same portrait staging and content-sized text boxes as apartment conversations.
func page(id: String, title: String, body: String, options: Array, actor := "", art := House.CLUB, required := false, direct := false, voices := [], cards := [], people := []) -> void:
	body = game.Ninth.display(game,body)
	var x := 389 if actor != "" else 230
	var w := 508 if actor != "" else 500
	if actor != "":
		home.conversation("asylum_"+id,actor,title,load(art),required)
	else:
		home.canvas("home_asylum_"+id,load(art))
		preload("res://scripts/dialogue_layout.gd").sheet(front.ui,Rect2(x-18,55,w+36,489),game)
		front.words(title,Rect2(x,74,w,54),24,GOLD)
		home.people_here("HERE TONIGHT",people,Vector2(23,145))
	if not required:
		var parents := {"topics":talk,"history":talk,"club_history":topics,"memory":topics,"question":topics,"business":talk,
			"regular":rail,"book":rail,"nora":band,"receipt_talk":after_hours,"together":home.room}
		front.ui.set_meta("menu_back",parents.get(id,floor_page))
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(x,145)
	scroll.size = Vector2(w,365)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	front.ui.add_child(scroll)
	var stack := VBoxContainer.new()
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stack.add_theme_constant_override("separation",7)
	scroll.add_child(stack)
	var greeting := game.contact_greeting(actor,"asylum",body) if id in ["nora","regular"] else game.opening_greeting(actor,body) if actor != "" else ""
	if greeting != "": Emphasis.paragraph(stack,greeting,PAPER,{},18,Speech.ranges(greeting,actor,true),game)
	var spans := Speech.ranges(body,actor,direct,voices)
	Emphasis.paragraph(stack,body,PAPER,Emphasis.phrases(body),18,spans,game)
	var returns := {"booth":talk,"nora":nora_chat,"book":house_book,"regular":rail_chat.bind(game.backstories.ids.get(actor,""))}
	if not required and actor != "" and returns.has(id) and Rumours.available(game,actor):
		options = options.duplicate()
		options.push_front([Rumours.CAPTION,home.show_rumour.bind(actor,returns[id],load(art)),Rumours.TOOLTIP])
	if not cards.is_empty(): show_fixture_cards(stack,cards)
	for row: Array in options:
		var choose: Callable = row[1]
		if row.size() > 3 and row[3] == "enquiry":
			choose = DialogueTopics.open.bind(game,actor,row[0],row[4],choose)
		var b: Button = front.action(row[0],Rect2(0,0,w-16,34),choose)
		b.reparent(stack,false)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.y = 33
		b.tooltip_text = row[2] if row.size()>2 else row[0]
		if id in ["offer","separation"] and row == options.front():
			Indicators.decision(b,true)
		if row.size() > 3 and row[3] == "gallery_game":
			var actions := front.ui.get_node("DialogueBox/ConversationActions") as HBoxContainer
			b.reparent(actions,false)
			actions.move_child(b,0)
			preload("res://scripts/dialogue_actions.gd").symbol(b,"challenge",row[2])
		if row[0] == Rumours.CAPTION: Rumours.decorate(b,game,actor)
		elif row.size() > 3 and row[3] == "heard":
			DialogueTopics.muted(b,"Already discussed. Hear your earlier exchange again.")
		elif row.size() > 3 and row[3] == "enquiry":
			DialogueTopics.enquiry(b,game,actor,row[4])
		if row==options.front(): b.grab_focus()
	if not required and id in ["regular","nora","booth","book"] and not options.any(func(row): return row.size() > 3 and row[3] == "gallery_game"):
		Challenge.add_to(stack,game,actor,home.play_home_challenge,false,"",true)

func talk(reply := "") -> void:
	if not House.owner_present(game):
		floor_page()
		return
	var id := House.on_duty(game)
	var r := House.book(game)
	var who: String = game.guests.cast[id].name
	if game.NightRoster.see(game,who,"asylum"): game.persist_profile()
	if game.Social.refuses(game,who):
		page("booth",who,game.Social.refusal(game,who),[["Back to the dance floor.",floor_page]],who,House.CLUB,false,true)
		return
	var line := House.greeting(game,id) if reply=="" else reply
	var choices := []
	if not House.turned(game) and not r.has("declined"):
		match House.stage(game):
			0: choices.append(["Who paid for the encore?",job.bind(0)])
			2: choices.append(["Show her the cornet player’s stubs.",job.bind(2)])
			3:
				if House.next_commission_ready(game,3): choices.append(["Why is a coat hanging in the office?",job.bind(3)])
			5: choices.append(["Give her Bess’s signed ticket.",job.bind(5)])
			6:
				if House.next_commission_ready(game,6) and not game.Relationships.reserved_club(game): choices.append(["Who sits in the third chair?",job.bind(6)])
			8:
				if House.decision_available(game,"accept") or not r.get("courtship_required",false) and not game.Relationships.reserved_club(game):
					choices.append(["Ask about the upstairs key.",offer])
				elif House.supper_due(game):
					choices.append(["Stay for our supper.",supper])
				elif House.courtship_available(game) and not r.has("courtship"):
					choices.append(["May I see you after closing?",arrange_supper])
	choices.append(["Sit with her a little longer.",topics])
	var personal := game.personal_conversation(who,true)
	if not personal.is_empty(): choices.append([personal[0],social_talk])
	if House.stage(game) < 8 and game.relationship_value(who) == 10 and game.Relationships.may_court(game,who):
		choices.append(["May I stay after closing?",private_word.bind(id)])
	if House.gallery_offer(game,id):
		choices.append(["I’d like the gallery card.",func():
			if House.give_gallery_card(game,id):
				talk("I told the porter to leave us the two chairs by the piano. You can come whenever I’m in." if id == "jeanette" else "I’ve signed your card myself. Take it to the gallery porter. You keep whatever you win.")])
	if House.invited(game) and not game.Relationships.reserved_club(game) and not game.fatigued():
		if game.state.get("visitor_duel",{}).has("asylum") or House.can_start_gallery(game):
			choices.append(["Shall we play Cassino?",gallery,"Join "+game.Ninth.display(game,who)+" at the private gallery table.","gallery_game"])
	if game.Ninth.active(game) and House.trust(game,id) >= 4:
		choices.append(["Ask about your life before the club.",shared_history,"Ask her in private.","enquiry","before_the_club"])
	choices.append(["Back to the dance floor.",floor_page])
	page("booth",game.guests.cast[id].name,line,choices,game.guests.cast[id].name,House.CLUB,false,reply=="")

func shared_history() -> void:
	if not House.owner_present(game): return
	var id := House.on_duty(game)
	if House.trust(game,id) < 4: return
	var actor: String = game.guests.cast[id].name
	var line := "One of us was dying. The other tried to get her through the initiation. The ritual left us with one body and two sets of memories. We were both here before the Palace played its first experiment." if id == "jeanette" else "We joined a small circle decades ago. When the initiation failed, I would not leave my sister to die. Neither of us understood what the remedy would require. The club belongs to both of us. It always has."
	if not House.disclose_history(game,id):
		talk("Let’s keep that for another evening.")
		return
	page("history",actor,line,[["Back to the booth.",talk]],actor,House.CLUB,false,true)

func arrange_supper() -> void:
	if not House.book_supper(game):
		talk()
		return
	var id := House.sponsor(game)
	var line := "Next time I’m in, wait till the boy’s collected the last coat. I’ll send him home with the tips. Come hungry. I always order too much." if id == "jeanette" else "On my next evening here, come after the last count. I’ll tell Albert to go home when he’s finished. I should like to eat one supper without the ledger between us."
	talk(line)

func supper() -> void:
	if not House.supper_due(game):
		talk()
		return
	var id := House.sponsor(game)
	var actor: String = game.guests.cast[id].name
	var line := "Jeanette comes back with two plates of chips from the kitchen. ‘Whenever I go home with somebody, I hear they spent the evening waiting for my sister to come out. I’d like to see you again. I want to know who you came to supper with.’" if id == "jeanette" else "Therese takes her spectacles off to wipe the steam from them. ‘I nearly wrote the girl’s address on the coat receipt. You made us respect what she had actually asked for. I hope you’d be as plain with me. Would you want another evening, if there were no share in the club at the end of it?’"
	var yes := "You, Jeanette. I’d like to see you again." if id == "jeanette" else "Yes. I’d come for you, Therese."
	page("supper",actor,line,[[yes,answer_supper.bind(true)],["I’d rather stay friends.",answer_supper.bind(false)],["I need a little time.",talk]],actor,House.CLUB,false,true)

func answer_supper(together: bool) -> void:
	if not House.answer_supper(game,together):
		talk()
		return
	var id := House.sponsor(game)
	var line := "Jeanette pulls the vinegar closer and nudges your knee with hers. ‘Good. Come back on my next shift, will you? I’d like to tell you what going home with me would mean.’" if id == "jeanette" else "Therese puts her hand on yours. ‘Come and see me the next time I’m in. There’s something about the rooms upstairs I need to tell you before either of us makes a promise.’"
	if not together:
		line = "Jeanette wipes her fingers on the paper. ‘Then we’ll finish these as friends. I expect to see you at the gallery table again.’" if id == "jeanette" else "Therese pours another cup. ‘I’m glad you told me. The porter has your name for the gallery. He may expect it to stay there.’"
	talk(line)

func private_word(id: String) -> void:
	var who: String = game.guests.cast[id].name
	if id != House.on_duty(game) or game.relationship_value(who) != 10 or not game.Relationships.may_court(game,who):
		talk()
		return
	var line := "You may. When the porter takes the last coat, stay right where you are. I’m rather fond of how the room looks with just you in it." if id == "jeanette" else "I leave the light on in the booth after closing. I used to tell myself it was for the accounts. Stay and have one quiet hour with me."
	page("private_word",who,line,[["Back to the booth.",talk]],who,House.CLUB,false,true)

func social_talk() -> void:
	var who: String = game.guests.cast[House.on_duty(game)].name
	var personal := game.personal_conversation(who,true)
	if personal.is_empty():
		talk()
		return
	var choices := []
	for i in personal[2].size():
		choices.append([personal[2][i][0],func():
			var reply := game.answer_personal_conversation(who,personal[0],i,true)
			talk(reply)])
	choices.append(["Back to the booth.",talk])
	page("topics",who,personal[1],choices,who,House.CLUB,false,true)

func topics() -> void:
	var id := House.on_duty(game)
	var choices := []
	for i in Lines.TOPICS[id].size():
		var asked: bool = House.book(game).get("answers",{}).has("%s/%d" % [id,i])
		choices.append([Lines.TOPICS[id][i][0],topic.bind(i),"Discuss this with her.","heard" if asked else "new"])
	if game.Ninth.active(game):
		choices.append(["What was here before the Asylum?",club_history,"Ask about the old supper hall.","enquiry","supper_hall"])
	choices.append(["Tell me about the two of you.",history.bind(-1)])
	choices.append(["Back to the booth.",talk])
	page("topics",game.guests.cast[id].name,"She turns her chair so you can hear each other over the band.",choices,game.guests.cast[id].name)

func club_history() -> void:
	if not House.owner_present(game): return
	var id := House.on_duty(game)
	var actor: String = game.guests.cast[id].name
	var line := "A supper hall. The landlord used to lock up as soon as people stopped ordering. In ’23 we got a key of our own. The first thing I did was pay the band to finish its set." if id == "jeanette" else "We took over a supper hall in 1923. The dance-floor repair cost more than the lease. I held back enough for the band’s wages all the same. People remember when a room pays on time."
	page("club_history",actor,line,[["Ask about something else.",topics]],actor,House.CLUB,false,true)

func history(selected: int) -> void:
	var id := House.on_duty(game)
	var guest: Dictionary = game.guests.cast[id]
	var line := "She sends the waiter away. The next tune is a slow one."
	var options := []
	for i in [2,5,7]:
		var row: Array = guest.topics[i]
		if selected==i: line = row[1]
		else: options.append([row[0],history.bind(i),"Ask about her past.","enquiry",row[1]])
	options.append(["Back to the booth.",talk])
	page("history",guest.name,line,options,guest.name,House.CLUB,false,selected>=0)

func topic(i: int) -> void:
	var id := House.on_duty(game)
	var row: Array = Lines.TOPICS[id][i]
	var key := "%s/%d" % [id,i]
	var answers: Dictionary = House.book(game).get("answers",{})
	if answers.has(key):
		page("memory",row[0],row[2+3*int(answers[key])],[["Ask about something else.",topics],["Back to the dance floor.",floor_page]],game.guests.cast[id].name,House.CLUB,false,true)
		return
	var choices := []
	for n in 2:
		if id=="jeanette" and i==1 and n==1 and game.Relationships.reserved_club(game): continue
		choices.append([row[1+n*3],answer.bind(id,i,n)])
	choices.append(["Let the question pass.",topics])
	page("question",row[0],"She leans closer to hear what you think.",choices,game.guests.cast[id].name)

func answer(id: String,i: int,n: int) -> void:
	if House.answer(game,id,i,n):
		var reply: String = Lines.TOPICS[id][i][2+n*3]
		if not reply.begins_with("‘"): reply="‘"+reply+"’"
		if not House.invited(game) and House.trust(game,id) >= 2 and not game.Relationships.reserved_club(game):
			reply += " Before you leave she asks you to come back on her next evening here. " + House.SHIFT_HOURS
		talk(reply)
	else: talk("The conversation was interrupted. Ask me again in a minute.")

func advance_step(step: int, allegiance: String, reply: String) -> void:
	if not House.advance_job(game,step,allegiance):
		talk("We had better leave it there for now.")
		return
	if step in [2,5]:
		var closing_act := 1 if step == 2 else 2
		if House.act(game) > closing_act:
			reply += " ‘Come by another evening. I’ve got to see to the floor.’"
		else:
			reply += " ‘Come and see me after your next set of league fixtures. I’ll save you a seat.’"
	talk(reply)

func job(step: int) -> void:
	var id := House.on_duty(game)
	var jean := id=="jeanette"
	var line := ""
	var choices := []
	match step:
		0:
			line = "The crowd paid for three encores. Nora Pym got paid for two. Catch her by the bandstand before somebody makes a thief of my cloakroom boy." if jean else "My receipts show three paid requests. The band envelope covers two. Would you ask Nora Pym for her stubs at the bandstand? I won’t dock a boy’s wages on a guess."
			choices.append(["I’ll ask at the bandstand.",advance_step.bind(0,"","She tears a corner off the programme for you. ‘Show her that. She keeps the stubs in her mute.’")])
		2:
			line = "Three stubs. The last bears the cashier’s own initials. He took the money after the cloakroom boy went home. The player is owed a shilling. How should the house settle it?"
			choices.append(["Pay the band tonight. Spare the boy a public apology.",advance_step.bind(2,"jeanette","The cornet player gets a shilling and calls the boy up to sing. The owner writes his name above tomorrow’s first set.")])
			choices.append(["Have the cashier sign the correction so it sticks.",advance_step.bind(2,"therese","The owner countersigns the entry and pays the player. The boy gets a clean copy to keep with his wages.")])
		3:
			line = "‘Good wool, bad luck. Somebody’s gone out in the rain without it.’ She fingers the split ticket. ‘Bess Snow at the Blue Note says it belongs to her sister. Will you take our half?’" if jean else "‘We take care of coats here. This one’s been claimed twice.’ She hands you half a ticket. ‘Bess Snow serves at the Blue Note. Ask whether she has the other half. Don’t ask for her sister’s address.’"
			choices.append(["I’ll take the ticket to Bess at the Blue Note.",advance_step.bind(3,"","She folds the ticket into a tram schedule. ‘Ask for the server when you get to the table.’")])
		5:
			line = "The halves match, right down to the torn loop of the six. Bess has signed for the coat. She wants her sister to have it without the landlady learning where she sleeps."
			choices.append(["Let her collect it at the stage door after the last set.",advance_step.bind(5,"jeanette","They hang the coat behind the curtain. Next morning there’s a bunch of violets in its place. The landlady never gets a name.")])
			choices.append(["Take Bess’s receipt. Have the porter deliver it to her at work.",advance_step.bind(5,"therese","The porter takes a parcel to the Blue Note. The receipt stays in the safe with Bess’s name on it and no address.")])
		6:
			line = "‘Our first partner was the pawnbroker,’ she says. ‘He put up the piano. We played him for it on this table. I’d like to see what you do when the house could really be yours.’" if jean else "‘I bought these chairs in a set of three. We were two signatures short of respectable then. If you’d like us to consider a third partner, take a private deal from either of us.’"
			if House.invited(game): choices.append(["Put up the chair. I’ll play.",advance_step.bind(6,"","The porter sets the gallery for two. ‘Come in when one of us is here. Lose and you may try again.’")])
			else: line += " First, one of the owners needs to put your name on the gallery list."
	choices.append(["Leave it for another evening.",talk])
	page("business",game.guests.cast[id].name,line,choices,game.guests.cast[id].name,House.CLUB,false,step==0)

func band() -> void:
	var people := []
	if game.at_night_post("Nora Pym","asylum"):
		people.append(["Nora Pym",nora_chat,game.NightRoster.busy(game,"Nora Pym","asylum")])
	if game.off_duty_contact("Asylum cornet player","asylum"):
		people.append(["Asylum cornet player",home.off_duty_conversation.bind("Asylum cornet player","asylum",load(House.CLUB),band),game.NightRoster.busy(game,"Asylum cornet player","asylum")])
	var line := "The bell of a muted cornet catches the light as the band starts another chorus."
	if not people.is_empty() and people[0][0] == "Nora Pym" and people[0][2] == "":
		line = "Nora sets her cornet on the piano between numbers. The band has a few minutes before the next set."
	if House.stage(game) == 1 and not game.at_night_post("Nora Pym","asylum"):
		var day: String = game.NightRoster.next_chat_day(game,"Nora Pym","asylum")
		if not day.is_empty(): line += " Nora’s name is on the programme for " + day + ". There’s a break after her first number."
	var new_sighting := false
	for performer: Array in people:
		if game.NightRoster.see(game,performer[0],"asylum"): new_sighting = true
		if not str(performer[2]).is_empty(): line += " " + str(performer[2])
	if new_sighting: game.persist_profile()
	page("band","At the bandstand",line,[["Back to the floor.",floor_page]],"",House.CLUB,false,false,[],[],people)

func nora_available() -> bool:
	return game.at_night_post("Nora Pym","asylum") and game.NightRoster.busy(game,"Nora Pym","asylum").is_empty()

func nora_chat(reply := "") -> void:
	if not nora_available():
		band()
		return
	if game.NightRoster.see(game,"Nora Pym","asylum"): game.persist_profile()
	var r := House.book(game)
	var line := "‘I’ve a minute before the next set. Once Frank calls the tune, I’m his for three choruses.’"
	var options := []
	if House.stage(game)==1:
		line += " Nora recognises the torn programme and shakes three paid-request stubs out of the mute. ‘The cashier signed the third himself. Our boy had gone for his tram.’"
		var owner_here := House.owner_present(game)
		options.append(["Take the three stubs to the booth." if owner_here else "Keep the stubs for the proprietor’s next shift.",func():
			if not House.advance_job(game,1): return
			if House.owner_present(game): talk("She spreads the three stubs under the reading lamp.")
			else: booth_hours()])
	elif r.has("band"):
		line += " The cloakroom boy sings the opening chorus." if r.band=="jeanette" else " The player signs for her full envelope before the set."
	var booking: Dictionary = r.get("proprietor_fixture", {})
	if booking.get("beat", -1) == 2:
		match booking.terms:
			"house": line += " Nora takes the middle eight alone. The buzz has gone from her cornet valve."
			"contract": line += " Nora slips the carbon of tonight’s fee receipt under the lining of her cornet case."
			"gate": line += " Nora taps the button on her cuff. Two girls on the front bench lift their wrists to show her the matching pair."
	if House.partner(game) or House.GIFTS.jeanette in r.get("items",[]):
		line += " The bandleader waits for you to call the next set."
		for i in Lines.MUSIC.size():
			options.append([Lines.MUSIC[i],set_music.bind(i)])
	add_weekly_question(options,"Nora Pym",nora_chat,nora_chat,nora_available)
	var recollection := game.Household.venue_date_recollection(game,"Nora Pym","asylum")
	if not recollection.is_empty(): options.append([recollection.topic,nora_chat.bind(recollection.line)])
	if game.Household.friendship_available(game,"Nora Pym","asylum") or game.Household.date_due(game,"Nora Pym"):
		options.append(["Talk away from the stand.",preload("res://scripts/household_dialogue.gd").show.bind(home,"Nora Pym",nora_chat,true,"quiet","","asylum")])
	options.append(["Back to the bandstand.",band])
	if not reply.is_empty(): line = "‘" + reply + "’\n\n" + line
	page("nora","Nora Pym",line,options,"Nora Pym",House.CLUB)

func add_weekly_question(options: Array, actor: String, back: Callable, answered: Callable, available: Callable) -> void:
	var question := game.personal_conversation(actor,true)
	if not question.is_empty():
		options.append([question[0],weekly_question.bind(actor,back,answered,available)])

func weekly_question(actor: String, back: Callable, answered: Callable, available: Callable) -> void:
	var question := game.personal_conversation(actor,true)
	if question.is_empty() or not available.call():
		back.call()
		return
	var choices := []
	for i in question[2].size():
		choices.append([question[2][i][0],func():
			if not available.call():
				back.call()
				return
			var reply := game.answer_personal_conversation(actor,question[0],i,true)
			answered.call(reply if not reply.is_empty() else "That reply couldn’t be saved. Try again.")])
	choices.append(["Back to the conversation.",back])
	page("weekly",actor,question[1],choices,actor,House.CLUB,false,true)
	front.ui.set_meta("menu_back",back)

func set_music(i: int) -> void:
	if House.programme(game,i): nora_chat()

func rail() -> void:
	var night := int(game.apartment().night)
	var line: String = Lines.GOSSIP[House.act(game)-1][posmod(night,2)]
	var r := House.book(game)
	if House.partner(game) and game.off_duty_contact("Gallery porter","asylum"): line += " The porter swings the little gate open for you. ‘Your usual place, boss?’"
	elif game.tailor_progress()>=4: line += " Somebody recognises you. Two dancers want to know if the papers counted your last sweep."
	if r.has("coat"): line += " A bunch of violets hangs at the stage door." if r.coat=="jeanette" else " Bess left a card at the rail. Her sister has her coat back."
	if House.bill_copy(game)!="": line += " "+House.bill_copy(game)
	var options := [["Visit the owners’ booth.",talk if House.owner_present(game) else booth_hours],["Back to the floor.",floor_page]]
	var people := []
	if game.off_duty_contact("Gallery porter","asylum"):
		var speak: Callable = house_book if House.partner(game) or House.GIFTS.therese in r.get("items",[]) else home.off_duty_conversation.bind("Gallery porter","asylum",load(House.CLUB),rail)
		people.append(["Gallery porter",speak,game.NightRoster.busy(game,"Gallery porter","asylum")])
	if House.stage(game)>=5 and not House.partner(game):
		line += " Two guests go upstairs before the photographer takes his magnesium lamp out of its case."
	elif House.stage(game)>=2 and not House.partner(game) and game.off_duty_contact("Gallery porter","asylum"):
		line += " The biscuits beside the office tea have hardly been touched. The porter takes them home for his children."
	var regular := rail_guest()
	if regular!="":
		var actor := game.social_actor(regular)
		people.append([actor,rail_chat.bind(regular),game.NightRoster.busy(game,actor,"asylum")])
	var seen := false
	for person: Array in people:
		if game.NightRoster.see(game,person[0],"asylum"): seen = true
	if seen: game.persist_profile()
	page("rail","At the brass rail",line,options,"",House.CLUB,false,false,[],[],people)

func rail_guest() -> String:
	if not game.story_available(): return ""
	for id in ["nell","kit"]:
		if not House.barred_persona(game,id) and game.Company.present(game,id) and game.at_night_post(game.social_actor(id),"asylum"): return id
	return ""

func rail_chat(id: String, answer := "", reply := "") -> void:
	if id!=rail_guest() or not game.NightRoster.busy(game,game.social_actor(id),"asylum").is_empty():
		rail()
		return
	var who := game.social_actor(id)
	if game.NightRoster.see(game,who,"asylum"): game.persist_profile()
	var friend: bool = game.Company.book(game).friends.has(id)
	var line := ""
	if answer=="hand":
		line = "‘Big Cassino. Worth two on its own. My father would sooner give you his boots than trail that ten. Still, if a girl builds to ten, she’d better have kept another ten in her hand.’ She shifts the sugar cubes to show you." if id=="nell" else "‘Look at the spades after a sweep. Everybody remembers the slap on the table. Hardly anybody remembers the little two that went with it.’ Kit nudges a black button across the rail."
	elif answer=="club":
		line = "‘Miss Jeanette had the rope taken down so my brother could hear the last chorus from the door. Miss Therese made the porter put a chair there. Funny thing. They both noticed his bad foot.’" if id=="nell" else "‘When they bought the place the windows stuck open. First job I got was to fit blinds inside them. Paid me for two shifts though it took one. Said the second was for coming after dark.’"
	elif House.partner(game): line = "‘I knew you when the price of a tram fare mattered. Now you’ve a lift of your own! Buy me a dance, boss.’" if id=="nell" else "‘New name on the deed, same squeak in the gallery hinge. Tell your better half I’ll see to it Monday.’"
	elif game.Relationships.reserved_club(game):
		var family: Dictionary=game.Relationships.find(game,game.Relationships.FAMILY)
		var partner: String=game.Relationships.player_name(game,family.owner)
		if family.owner==id:
			line = "‘Still feels odd letting myself in upstairs. Jeanette keeps leaving a light on for me,’ Nell says." if id=="nell" else "‘I put a third hook in for my coat upstairs. Therese made me invoice her for the brass,’ Kit says."
		else: line = "‘I saw %s take the owners’ breakfast tray up. Three cups on it now,’ Nell says." % partner if id=="nell" else "‘Fitted a third hook for %s’s coat upstairs. Had to match the other two,’ Kit says." % partner
	elif friend: line = "‘There you are. I kept an elbow on your bit of rail. Settle an argument for me?’"
	elif game.tailor_progress()>=4: line = "‘They called your name on the wireless. Come here and settle a question before I lose a whole evening to it.’"
	else: line = "‘You play, don’t you? I’ve been making a hand out of sugar lumps and I’m running out of sugar.’"
	var choices := []
	choices.append(["Show me the hand.",rail_chat.bind(id,"hand"),"Ask about the cards on the rail.","enquiry","rail_hand"])
	choices.append(["How do you know the owners?",rail_chat.bind(id,"club"),"Ask how they met the owners.","enquiry","rail_club"])
	add_weekly_question(choices,who,rail_chat.bind(id),func(weekly_reply: String):
		rail_chat(id,"",weekly_reply),func(): return id == rail_guest() and game.NightRoster.busy(game,who,"asylum").is_empty())
	choices.append(["Leave them to the music.",rail])
	if not reply.is_empty(): line = "‘" + reply + "’\n\n" + line
	page("regular",who,line,choices,who)

func after_hours(close := false) -> void:
	if not House.partner(game):
		home.room()
		return
	if not House.owner_present(game):
		page("together","Upstairs",House.owner_absence(game),[["Stay in our rooms.",home.room]],"",House.SUITE)
		return
	var id := House.on_duty(game)
	var line := House.greeting(game,id)
	if close:
		if id==House.book(game).sire:
			line = "She pulls you down onto the cushions. ‘Five minutes before they miss us, love. Possibly six if the drummer takes requests.’ Outside, the tune changes twice." if id=="jeanette" else "She looks over the rim of her spectacles and kisses your wrist. ‘There. Let them ring the bell. My partner and I are in a very important meeting.’"
		else:
			line = "She rests her head on your shoulder. ‘I used to think family meant having no choice. I rather like having chosen you.’"
	var options := [["Go downstairs together.",floor_page],["Stay in our rooms.",home.room]]
	options.append(["Give up my share and end our relationship.",breakup])
	if House.book(game).get("proprietor_fixture",{}).get("beat",-1)==2:
		options.push_front(["How did Nora’s booking work out?",func():
			var terms: String=House.book(game).proprietor_fixture.terms
			page("receipt_talk",game.guests.cast[id].name,House.SPONSOR_TERMS[terms][4 if id=="jeanette" else 5],[["Stay together upstairs.",after_hours]],game.guests.cast[id].name,House.SUITE,false,true)])
	if not close: options.push_front(["Sit beside her by the window.",after_hours.bind(true)])
	page("together",game.guests.cast[id].name,line,options,game.guests.cast[id].name,House.SUITE,false,not close)

func breakup() -> void:
	if not House.partner(game): return
	if not House.owner_present(game):
		after_hours()
		return
	var id := House.on_duty(game)
	var response := "‘All three keys or none. If you give yours back, don’t come knocking when you’re lonely.’ She has stopped smiling." if id=="jeanette" else "‘You would surrender your share and leave us both. I will send your things to your old flat. The porter will never admit you again. Is that your decision?’"
	page("separation",game.guests.cast[id].name,response,[["Return my key. We’re through.",leave_family],["Keep my key. I want to stay.",after_hours]],game.guests.cast[id].name,House.SUITE,true)

func leave_family() -> void:
	if House.leave_family(game):
		home.notice="Your trunks are at the old flat. The third key stayed behind."
		home.open_travel_map(House.ROUTE,true)
	else:
		breakup()

func proprietor_fixture() -> void:
	if not House.partner(game):
		home.room()
		return
	var entry: Dictionary = House.book(game).get("proprietor_fixture",{})
	var options := []
	var line: String
	var art := House.CLUB
	if entry.get("beat",0)<2 and not House.fixture_cast_ready(game):
		page("fixture","Nora’s first purse",House.fixture_lead(game),[["Back to the dance floor.",floor_page]],"",art)
		return
	if entry.is_empty():
		line="The porter meets you with the book open. ‘Nora Pym, our cornet player, won her gallery qualifier. Mr Dacre put up the fee. His contract says he gets her purse, too.’ Nora reads it twice. ‘I signed it. If you can get me a game on other terms, I’ll play it.’ The porter turns the book towards you. Either of the other owners could sign. Tonight he came to you."
		for terms in House.SPONSOR_TERMS:
			options.append([House.SPONSOR_TERMS[terms][0],func():
				if House.sign_fixture(game,terms): proprietor_fixture()])
	else:
		var bill: Array=House.SPONSOR_TERMS[entry.terms]
		if int(game.apartment().night)<int(entry.due):
			line=bill[1]+" The porter chalks the fixture up for tomorrow evening."
		elif entry.beat==2:
			line=bill[3]
		else:
			art=House.CLUB if entry.terms=="gate" else House.PRIVATE
			line=bill[2] if entry.beat==0 else House.FIXTURE_HANDS[entry.terms][3]
			if entry.beat==1: line+=" The scorer enters the sweep. The porter breaks the seal on the purse."
			options.append(["Watch the last capture." if entry.beat==0 else "Stay while the porter settles.",func():
				if House.advance_fixture(game,entry.beat): proprietor_fixture()])
	options.append(["Back to the dance floor.",floor_page])
	var cards: Array=House.FIXTURE_HANDS[entry.terms].slice(0,3) if entry.get("beat",-1)==1 else []
	var people := []
	if game.at_night_post("Nora Pym","asylum"):
		people.append(["Nora Pym",nora_chat,game.NightRoster.busy(game,"Nora Pym","asylum")])
	if game.off_duty_contact("Gallery porter","asylum"):
		people.append(["Gallery porter",home.off_duty_conversation.bind("Gallery porter","asylum",load(art),proprietor_fixture),game.NightRoster.busy(game,"Gallery porter","asylum")])
	page("fixture","Nora’s first purse",line,options,"",art,false,false,["Gallery porter","Nora Pym"] if entry.is_empty() else [],cards,people)
	if entry.is_empty():
		var mark := preload("res://scripts/critical_decision.gd").new()
		front.ui.add_child(mark)
		mark.position = Vector2(700,75)

func show_fixture_cards(stack: VBoxContainer,cards: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",16)
	stack.add_child(row)
	for i in cards.size():
		var slot: String=cards[i]
		var face := {"id":slot,"rank":slot.substr(1).to_int(),"suit":slot.left(1)}
		var group := VBoxContainer.new()
		row.add_child(group)
		var label := Label.new()
		label.text=["On the cloth","","Nora plays"][i]
		label.custom_minimum_size.y=22
		label.add_theme_font_size_override("font_size",15)
		group.add_child(label)
		var tile := TextureRect.new()
		tile.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		tile.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tile.custom_minimum_size=Vector2(49,68)
		tile.texture=front.playing_cards.face(game.state.color,face)
		tile.tooltip_text=CassinoRules.card_name(face)
		tile.accessibility_name=tile.tooltip_text
		group.add_child(tile)
		if i==2 and front.settings.values.motion:
			tile.modulate.a=0
			tile.create_tween().tween_property(tile,"modulate:a",1.0,.45)


func house_book(reply := "") -> void:
	const PORTER := "Gallery porter"
	if not game.off_duty_contact(PORTER,"asylum") or not game.NightRoster.busy(game,PORTER,"asylum").is_empty():
		rail()
		return
	var line := "The porter points out who can be trusted with a private table. ‘Miss Jeanette likes a guest who listens when her girls play. Miss Therese knows the name of everyone who walks a girl to her tram.’"
	if House.partner(game): line += " Beneath their signatures there is room for yours. The night wages are entered before a penny of the three shares is taken."
	var options := []
	if House.partner(game):
		options.append(["Nora’s purse agreement",proprietor_fixture])
		var bill := House.bill_copy(game)
		if bill!="": line+=" "+bill
		else:
			line += " The night porter has left tonight’s bill for you to sign."
			options.append(["Open the dance floor to the late shift on the house.",sign_bill.bind("dance")])
			options.append(["Book a wireless gallery for tonight’s Cassino fixture.",sign_bill.bind("fixture")])
	var available := func(): return game.off_duty_contact(PORTER,"asylum") and game.NightRoster.busy(game,PORTER,"asylum").is_empty()
	add_weekly_question(options,PORTER,house_book,house_book,available)
	options.append(["Close the book.",rail])
	if not reply.is_empty(): line = "‘" + reply + "’\n\n" + line
	page("book","The house book",line,options,PORTER)

func sign_bill(event: String) -> void:
	if House.book_bill(game,event): house_book()

func receipt(actor: String, outcome: String) -> void:
	var options := [["Back to the private gallery.",gallery],["Return to the dance floor.",floor_page]]
	if House.owner_present(game) and game.guests.cast[House.on_duty(game)].name == actor:
		options.push_front(["Speak to "+actor,talk])
	page("receipt","The private gallery",outcome,options,actor,House.PRIVATE)

func gallery() -> void:
	var duel: Dictionary = game.state.get("visitor_duel",{})
	var invited := House.invited(game)
	var options := []
	var porter := game.off_duty_contact("Gallery porter","asylum")
	var line := "The porter checks a narrow ledger. ‘One of the owners has to give me your name.’ " + House.SHIFT_HOURS
	if not porter: line = "A sign on the rope reads ‘Admission by invitation of the proprietors.’ " + House.SHIFT_HOURS
	if game.Relationships.reserved_club(game):
		line = "The notice on the gallery door reads ‘Private house game’." if not porter else "The porter keeps the rope hooked. ‘The partners are playing a house game. There’s room on the dance floor.’"
	elif invited and duel.has("asylum"):
		line = "Your cards are where you left them."
		if game.fatigued(): line += " Visit Ward Seven on the World Map before taking your seat."
		else: options.append(["Return to the reserved deal.",front.launch.bind(game)])
	elif invited:
		line = ("The porter has your name." if porter else "Your name is on the gallery list.") + " One heads-up deal of Cassino, sweeps count. Leave drinks at the rail. Beat the owner on duty for her house keepsake and %d credits, once per owner." % game.credit_reward(8)
		if game.fatigued(): line += " Visit Ward Seven on the World Map before taking your seat."
		elif not House.owner_present(game): line += " " + House.owner_absence(game)
		elif game.Social.refuses(game,game.guests.cast[House.on_duty(game)].name):
			line += " The proprietor won’t sit with you tonight."
		elif House.can_start_gallery(game):
			options.append(["Take your seat.",play])
			if game.asylum_friendly_host().is_empty(): line += " No opponents are free for a friendly match right now."
			else: options.append(["Friendly match · no rewards",play_friendly])
		else: line += " Finish the reserved match or collect your pending prize before taking this seat."
	var people := []
	var art := House.PRIVATE if invited else House.CLUB
	if game.off_duty_contact("Gallery porter","asylum"):
		people.append(["Gallery porter",home.off_duty_conversation.bind("Gallery porter","asylum",load(art),gallery),game.NightRoster.busy(game,"Gallery porter","asylum")])
	options.append(["Back to the dance floor.",floor_page])
	page("gallery","The private gallery" if invited else "Beyond the velvet rope",line,options,"",art,false,false,["Gallery porter"],[],people)

func play_friendly() -> void:
	if game.join_asylum_friendly(): front.launch(game)
	else: gallery()

func play() -> void:
	if House.enter(game): front.launch(game)
	else: gallery()

func offer() -> void:
	if game.Relationships.reserved_club(game):
		gallery()
		return
	var relationship: Dictionary=game.Relationships.current(game)
	if not relationship.is_empty():
		page("commitment","The third key","You’re already with "+game.Relationships.other_name(game,relationship)+". Speak with your partner before accepting the key.",[["Back to the floor.",floor_page]])
		return
	var id := House.sponsor(game)
	var actor: String = game.guests.cast[id].name
	if not House.owner_present(game) or id != House.on_duty(game):
		page("upstairs_hours","The upstairs key","The porter asks you to come back when %s is in. %s" % [actor,House.SHIFT_HOURS],[["Back to the floor.",floor_page]])
		return
	if not House.decision_available(game,"accept"):
		page("upstairs_hours","The upstairs key",House.lead(game),[["Back to the booth.",talk]])
		return
	var intro := "She shows you upstairs alone. "
	var line := "‘It’s a vampire club, darling. Half the people downstairs come here for exactly the reason you think. The other half come to us. I want you to know the difference before you kiss me. I can turn you. You’d live here with us. Three names on the deed, three equal shares. But no going back to mornings.’" if id=="jeanette" else "‘We are vampires. The private rooms shelter others like us. We wanted to know what you did when someone put money or a confidence in your hands. I can offer you my blood, my home and an equal third of everything we own. You understand that you would die, and wake up changed?’"
	if game.guests.signed_slip(game,id) or game.guests.signed_slip(game,game.guests.other_sister(id)):
		intro += "The two signatures on your score slip are on the deed too. This time she leaves the third line for you. "
	line += " Taking her blood will turn this character for good. Even if you leave the Asylum, you will remain a vampire."
	page("offer",actor,intro+line,[["Yes. Kiss me. I want the third key.",decide.bind("accept")],["No. I’ll keep my life and my seat downstairs.",decide.bind("decline")],["I need time to think.",floor_page]],actor,House.SUITE,true)

func decide(choice: String) -> void:
	if House.decision(game,choice):
		if choice=="accept": film()
		else: talk()
	else: offer()

func film() -> void:
	var r := House.book(game)
	var id: String = r.chosen
	var shot := int(r.film)
	var next := func():
		if not House.next_shot(game,shot): return
		if House.partner(game): home.room()
		else: film()
	var frames: Array[Texture2D] = []
	var art: Texture2D
	if shot==1:
		if front.settings.values.motion:
			for pose in range(1,5):
				frames.append(load(FILM_ART+"%s_%d.webp" % [id,pose]))
			art = frames.front()
		else:
			art = load(FILM_ART+id+"_3.webp")
	elif shot==0 or shot==3:
		art = load(FILM_ART+id+"_offer.webp")
	else:
		art = load(FILM_ART+"asylum_suite_panelled.webp")
	home.canvas("home_asylum_embrace",art)
	front.background.material = null
	# Let the last dance fall quiet at the bite. The rain is the first sound on waking.
	if shot in [1,2]: front.soundtrack.volume_db = front.settings.music_db()-15.0
	show_film_art(art,frames,shot)
	var caption := PanelContainer.new()
	var trim: StyleBoxFlat = front.style(Color("#121320ed"),Color("#987349"))
	trim.set_content_margin_all(12)
	caption.add_theme_stylebox_override("panel",trim)
	caption.name = "FilmCaption"
	caption.add_to_group(&"dialogue_requires_answer")
	# A bottom-aligned column leaves the painting visible above each caption.
	var lower_third := VBoxContainer.new()
	lower_third.name = "FilmSubtitles"
	lower_third.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lower_third.position = Vector2(36,350)
	lower_third.size = Vector2(888,228)
	lower_third.alignment = BoxContainer.ALIGNMENT_END
	front.ui.add_child(lower_third)
	lower_third.add_child(caption)
	var stack := VBoxContainer.new()
	caption.add_child(stack)
	var header := HBoxContainer.new()
	stack.add_child(header)
	var title := Label.new()
	title.text = ["After the last dance","The embrace","The first night","The third key"][shot]
	title.add_theme_color_override("font_color",GOLD)
	title.add_theme_font_size_override("font_size",19)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var button: Button = front.action("Go to our rooms." if shot==3 else "Continue",Rect2(0,0,160,34),next)
	button.reparent(header,false)
	button.custom_minimum_size = Vector2(155,34)
	button.tooltip_text = "Enter your shared home." if shot==3 else "Continue to the next scene."
	var copy: String = Lines.FILM[id][shot]
	var actor: String = game.guests.cast[id].name
	var voices := [actor,"You"] if id=="therese" and shot==1 else []
	Emphasis.paragraph(stack,copy,PAPER,{},17,Speech.ranges(copy,actor,false,voices),game)
	if shot==3: Emphasis.paragraph(stack,House.SWEEP_SIGHT,Color("#ffb7bd"),{},15)
	button.grab_focus()

func show_film_art(art: Texture2D, poses: Array[Texture2D], shot: int) -> void:
	var stage := preload("res://scripts/stage_layout.gd")
	var frame := Control.new()
	frame.name = "FilmFrame"
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_contents = true
	front.ui.add_child(frame)
	stage.cover_viewport(frame,1)
	var scene := stage.backdrop(frame)
	scene.texture_filter = stage.scaled_art_filter(front.settings.texture_filter())
	scene.texture = art
	front.background.hide()
	if not front.settings.values.motion: return
	# The view rises gently from pillow height as the player's eyes adjust.
	scene.offset_top = -24 if shot==2 else -2
	scene.offset_bottom = 2 if shot==2 else 14
	var pan := scene.create_tween().set_trans(Tween.TRANS_SINE).set_parallel()
	pan.tween_property(scene,"offset_top",-2 if shot==2 else -18,4.3)
	pan.tween_property(scene,"offset_bottom",22 if shot==2 else 3,4.3)
	if shot==1:
		# Keep the lamp and the quilt aligned through the approach, then cut on the bite.
		var outgoing := stage.backdrop(scene)
		var beats := frame.create_tween()
		for i in range(1,poses.size()):
			beats.tween_interval([1.0,.86,1.22][i-1])
			var change_pose := func(previous: Texture2D,following: Texture2D):
				outgoing.texture = previous
				outgoing.modulate.a = 1
				scene.texture = following
			beats.tween_callback(change_pose.bind(poses[i-1],poses[i]))
			beats.tween_property(outgoing,"modulate:a",0.0,.16 if i<3 else .07)
		beats.tween_interval(.30)
		beats.tween_property(scene,"modulate",Color("#453949"),1.2)
	elif shot==2:
		scene.modulate = Color("#261f2c")
		scene.create_tween().set_trans(Tween.TRANS_SINE).tween_property(scene,"modulate",Color.WHITE,1.85)

func vacant() -> void:
	var leave: Callable = home.open_travel_map.bind(home.harbour_route("Your old apartment",House.VACANT),false,vacant)
	page("vacant","The old apartment","Your old apartment doesn’t seem to have a new resident yet. The mark where the desk stood is still there.",[["World Map",leave]],"",House.VACANT)
	front.ui.set_meta("menu_back",leave)
