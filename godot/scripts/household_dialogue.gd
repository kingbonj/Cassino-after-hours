extends RefCounted

const Bond = preload("res://scripts/household.gd")
const Replies = preload("res://scripts/statement_panel.gd")
const Indicators = preload("res://scripts/quest_indicators.gd")
const Speech = preload("res://scripts/spoken_text.gd")

# Only callers at explicitly social pauses open this conversation.
static func show(host, who: String, back: Callable, at_home: bool, moment := "quiet", message := "", site := "") -> void:
	var game: CassinoCampaign=host.game
	if not at_home and game.match_in_progress():
		back.call()
		return
	var living := Bond.resident(game)==who
	var contact: String = site if not site.is_empty() else ("" if at_home else str(game.venue().id))
	if not living and message.is_empty() and moment != "date_result" and not Bond.eligible(game,who) and not Bond.date_due(game,who) and not Bond.friendship_available(game,who,contact):
		back.call()
		return
	if not living and (Bond.proposal_pending(game,who) or (moment == "quiet" and message.is_empty() and Bond.initiate_proposal(game,who))):
		moment = "proposal"
	var line:=message
	var choices: Array=[]
	if living:
		if line.is_empty():
			line = Bond.away_greeting(game,who) if not at_home else ""
			if line.is_empty(): line = Bond.greeting(game)
		if moment=="part":
			line="Put the spare key on the table and ask to live separately?"
			if who == "Lionel Ash" and game.Ninth.ash_meeting_booked(game):
				line += "\n\nLionel sets the key down. ‘If we do this, give the note back to the secretary. I won’t be the one to take you in.’"
			choices.append(["Yes. I think we should live apart.",func():
				if Bond.part(game): back.call(),true])
			choices.append(["Keep our home together.",show.bind(host,who,back,at_home)])
		else:
			var visits := Bond.memories(game,who)
			var memory: String = "You compare scores till the last tram goes by." if Bond.custom_companion(game) else visits[int(game.apartment().night)%visits.size()]
			choices.append(["Sit together for a little while.",show.bind(host,who,back,at_home,"home","The kettle grows cold while you sit together. "+memory)])
			if at_home and who == "Marcel Finch" and Bond.can_tell_marcel(game):
				var question := "Ask Marcel what happened at the Palace." if game.Ninth.palace_source_named(game) else "Tell Marcel you spoke to Ren."
				choices.append([question,func():
					var answer := Bond.tell_marcel(game)
					if not answer.is_empty(): show(host,who,back,true,"after_shift",answer)])
			if at_home and who == "Alice Dyer" and not Bond.alice_after_title(game).is_empty():
				choices.append(["Ask Alice about her shift.",func():
					var account := Bond.hear_alice_after_title(game)
					if not account.is_empty(): show(host,who,back,true,"after_shift",account)])
			var evening := Bond.evening_request(game,who)
			var in_flat := at_home and Bond.home_tonight(game)
			var status := Bond.evening_status(game,who)
			var due := Bond.next_home_night(game,who,int(game.apartment().night)+1) if status in ["","missed","postponed"] and in_flat else -1
			if due >= 0:
				var weekday := Bond.evening_day(game,due)
				var request := {"missed":"We missed our evening. Could we try %s?","postponed":"Could we try %s for our evening?"}.get(status,"Set aside %s evening for us.") as String
				choices.append([request % weekday,func():
					if Bond.reserve_evening(game,who):
						show(host,who,back,at_home,"home","I’ll be home on %s. Let’s keep that evening for ourselves." % weekday)])
			elif in_flat and status == "planned" and game.apartment().night == evening.night:
				choices.append(["Spend the evening you promised.",func():
					if Bond.keep_evening(game,who):
						show(host,who,back,at_home,"home",Bond.shared_evening_text(game,who))])
			if Bond.vampire_in(game,Bond.home_link(game))=="":
				choices.append(["Talk about living separately.",show.bind(host,who,back,at_home,"part")])
	elif moment=="proposal":
		line=Bond.proposal_line(game,who)
		choices.append(["Yes. Come and live with me.",func():
			if Bond.answer_proposal(game,who,true):
				show(host,who,back,at_home,"home","I’ll bring my things when I’ve an evening free. Leave a little room by the door for me."),true])
		choices.append(["I like what we have. Let’s keep our own places.",func():
			if Bond.answer_proposal(game,who,false):
				show(host,who,back,at_home,"rebuff",Bond.proposal_refusal(who))])
	elif Bond.date_due(game,who) and not Bond.date_at_venue(game,who,at_home,contact):
		var record := Bond.social_attempt(game,who)
		var booked: String = record.get("date_site","")
		line = Bond.date_line(who) if booked.is_empty() else Bond.appointment_line(game,who,booked,record.get("friend_appointment",false))
	elif Bond.date_due(game,who):
		match who:
			"Gus Vale": line = "I’ve put the kettle on. Alf’s behind the counter. We’ve time for a cup."
			"Dorian Quill": line = "I’ve made room for your chair. What have you brought to read?"
			"Ida Sill": line = "Dot’s taking the keys. I’ll meet you at the theatre door at half past. Would you like the second ticket?"
			"Dot Pike": line = "Last glass away. I’ve a penny for chips and nothing left to count tonight. Shall we walk?"
			"Hettie Pike": line = "The last wash is out. Come round by the long road with me? I’d like your company when there isn't a fixture on."
			"Agnes Roe": line = "I’ve washed the grit off my hands. If you find me a flat stone, I’ll promise to get it at least halfway across the water."
			"Kit": line = "That hinge can wait till tomorrow. Shall we walk down before the quay lamp goes out?"
			"Milo Chen": line = "The towels are up and the bicycle shop stays lit till eight. Come with me?"
			"Cellar cashier": line = "The drawer’s locked. I brought the riddle with me. It needs a table without a column of figures in the way."
			"Osric Bell": line = "The case is under Ida’s counter. I paid her for neither storage nor advice. Shall we walk?"
			"Connie Reed": line = "I finished the count early. The music shop still has its window lit. Come with me?"
			"Vi Croft": line = "I’ve hung up the chalk rag. The baker leaves his bench out till he shuts. Will you come and sit with me?"
			"Mara": line = "Will’s set out bowls for the others. I kept two by the little table. Sit down a minute before we decide where you’re eating."
			"Martin Fuse": line = "Will’s got the spare key. If he rattles it when we go, I’ll leave him to it. Shall we walk?"
			_: line = "I’m glad you came. Shall we take that walk together?"
		line = Bond.venue_courtship(who).get("arrival",line)
		var as_friends: bool = Bond.social_attempt(game,who).get("friend_appointment",false)
		for together in ([false] if as_friends else [true,false]):
			var caption := "Keep your evening as friends." if as_friends else ("Stay for the date." if together else "I’d rather stay friends.")
			choices.append([caption,func():
				var result := Bond.meet_date(game,who,together,contact)
				show(host,who,back,at_home,"date_result",result,contact),together])
	elif moment not in ["rebuff","date_result"]:
		if Bond.friendship_available(game,who,contact):
			choices.append(["Ask to meet as friends.",func():
				var reply := Bond.invite_friend(game,who,contact)
				show(host,who,back,at_home,"rebuff",reply,contact)])
		if line=="": line="There’s a moment to talk while the next tune starts."
		if Bond.can_flirt(game,who) and (Bond.venue_courtship(who).get("site", "") != "contact" or not contact.is_empty() or Bond.courtship_ready(game,who)):
			choices.append(["Seduction · "+Bond.advance_line(game,who),flirt.bind(host,who,back,at_home,contact)])
		if Bond.can_flirt(game,who) and Bond.tier(game,who)>=0 and Bond.venue_courtship(who).get("site","") != "contact":
			choices.append(["Keep them company for a while.",func():
				show(host,who,back,at_home,"quiet",Bond.spend_evening(game,who),contact)])
	if moment!="proposal" and moment!="part":
		choices.append(["Back",back])
	var optional_chat := moment != "part" and moment!="proposal"
	var spoken := (moment in ["rebuff","proposal","after_shift"] or Bond.date_due(game,who)) or (living and moment!="part" and (message=="" or message.begins_with("I’ll bring")))
	var rows: VBoxContainer
	if at_home:
		host.conversation("household",who,Speech.display_name(who),host.front.background.texture,moment=="part" or moment=="proposal")
		if optional_chat: host.front.ui.set_meta("menu_back",back)
		host.text_page([line],Rect2(389,145,505,140),19,host.PAPER,spoken)
		var spacing := 43 if choices.size() > 4 else 52
		for i in choices.size():
			var entry: Array=choices[i]
			var b: Button=host.front.action(entry[0],Rect2(389,290+i*spacing,505,spacing-6),entry[1])
			b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
			if str(entry[0]).begins_with("Seduction"): Replies.style_reply(b,"Charm")
			if entry.size() > 2 and entry[2]: Indicators.decision(b,true)
			if i==0: b.grab_focus()
	else:
		host.clear(host.overlay)
		host.conversation_stage(who)
		host.label_at(host.overlay,Speech.display_name(who),Rect2(392,98,500,44),26)
		var body: VBoxContainer=host.story_column(Rect2(392,157,505,120))
		host.story_paragraph(body,"",line,false,{},who,spoken)
		rows=host.dialogue_rows(Rect2(392,293,510,170))
		if moment in ["proposal","part"]:
			host.overlay.get_node("DialogueBox").add_to_group(&"dialogue_requires_answer")
		for entry: Array in choices:
			var b: Button=host.dialogue_reply(rows,entry[0],entry[1])
			if str(entry[0]).begins_with("Seduction"): Replies.style_reply(b,"Charm")
			if entry.size() > 2 and entry[2]: Indicators.decision(b,true)
			if b.get_index()==0: b.grab_focus()
		if optional_chat: host.rumour_choice(rows,who,show.bind(host,who,back,false,moment,message,contact))


static func flirt(host,who: String,back: Callable,at_home: bool,site := "") -> void:
	var contact: String = site if not site.is_empty() else ("" if at_home else str(host.game.venue().id))
	var result := Bond.approach(host.game,who,false,contact)
	if result.is_empty():
		show(host,who,back,at_home,"quiet","",contact)
	else:
		show(host,who,back,at_home,"proposal" if result=="welcomed" else "rebuff",result,contact)
