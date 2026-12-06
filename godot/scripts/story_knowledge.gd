extends RefCounted

const LocalInvestigations = preload("res://scripts/local_investigations.gd")

const ALICE_PHOTO_POSTSCRIPT := "That was my coat in the photograph. I still couldn’t tell you the boy’s name."

const SCENES := {
	"cellar": ["len/fish_sheet", "dyer/exhibition_alice", "dyer/exhibition_elias"],
	"boiler": ["len/pipe"],
	"billiards": ["len/train", "len/letter"],
	"lock-in": ["palace/mara_passage", "june/bellwether"],
	"speakeasy": ["lantern/raid", "lantern/tags"],
	"jazz": ["june/song", "june/child"],
	"carriage": ["rail/future_paper", "rail/len_and_alice", "len/rescue"],
	"salon": ["june/scarf", "salon/water"],
	"casino": ["palace/vessel"],
	"penthouse": ["palace/sky_pair", "palace/recurrence"],
	"vault": ["palace/plates", "palace/experiment", "palace/missing_patron", "palace/histories"],
}
const ABSENT_SCENES := {
	"cellar":["len/fish_sheet"], "boiler":[], "billiards":["len/letter"], "lock-in":["june/bellwether"],
	"speakeasy":["lantern/raid","lantern/tags"], "jazz":["june/disputed_score"], "carriage":["rail/future_paper","rail/len_and_alice","len/rescue"],
	"salon":["june/scarf","salon/water"], "casino":["palace/vessel"], "penthouse":["palace/sky_pair"],
	"vault":["palace/plates","palace/experiment","palace/missing_patron","palace/histories"]
}
const ROUTES := {
	"len/letter":[["player","Nell","letter from the player"],["Connie Reed","June","Connie’s private letter"]],
	"palace/sky_pair":[["Sylvia Crane","Dorian Quill","authorised copies"]],
	"town/future_signal":[["Nikola Tesla","Sylvia Crane","private copy"]],
	"town/film":[["Julian Bellis","Edwin Glass","private copy"]],
	"town/press_drafts":[["H. P. Lovecraft","Dorian Quill","private copy"]],
	"ash/recruitment":[["player","Ren Navarro","confidential tip"]],
	"lantern/tags":[["Otto Pines","Lionel Ash","staff conversation"]],
	"rumour/player_launch":[["Otto Pines","Lionel Ash","staff conversation"]],
}
const TOWN := {
	"whaling":"town/whaling_shed", "light":"town/offshore_bearing", "ward":"palace/harrow_wife",
	"tesla":"town/future_signal", "cinema":"town/film", "reading":"town/ship_returns",
	"press":"town/press_drafts", "hotel":"town/packet_guest",
}
const SOCIETY := {
	"2": ["palace/plates"],
	"4": ["vigil/interrupt"],
	"5": ["june/child"],
	"6": ["palace/experiment", "palace/missing_patron", "palace/elias_reserve"],
}
const TOWN_CONTACTS := {"tesla":"Sylvia Crane", "cinema":"Edwin Glass", "press":"Dorian Quill"}
const JOURNAL := {
	"dyer/train_photograph":["The Night Mail portrait","A passenger showed Alice a photograph of herself holding a boy’s hand. She could not place him."],
	"palace/vessel":["Finch’s launch photograph","The exhibition print shows a vessel at its launch. The yard inventory says it was never built."],
	"len/repair_docket":["Kit’s repair ticket","Len signed for Kit’s work on the Palace scorer’s drawer and left him a slip with a fish drawn on it. He never came back for it. Kit saw Mara on duty at the Palace kitchen that night."],
	"len/fish_sheet":["Len’s score sheet","Len marked Ambrose Flint’s name with a fish. Ask Flint at the Boiler Room what happened on the night of the flood."],
	"len/pipe":["The disconnected pipe","Flint showed you the warm pipe. He heard a voice call for Nell. Ask Connie Reed at the Green Rail, where she helped search for Len."],
	"len/letter":["Len’s letter","Connie Reed recovered the letter from the train. Len asks about Mara. Ask her at the Blind Door about the night he vanished."],
	"june/bellwether":["June’s Blue Note address","The Blind Door lead gives June’s address at the Blue Note."],
	"june/child":["Two accounts of a family","June remembers a child recovering and a second woman who could name every birthday. Each woman remembers raising him. Neither account tells you who would come back if the experiment were reversed."],
	"rail/future_paper":["The Night Mail dateline","You saw a newspaper aboard the Night Mail. It dated the harbour flood to the day after your journey."],
	"lantern/tags":["The launch tag","Hester Bloom recovered Silas Key’s launch tag. The staff saw the raiders go for the expedition papers. The tag connects the launch to the raid."],
	"town/future_signal":["The receiver at Tesla’s workshop","The receiver printed a call sign and a score after Tesla pulled the lead."],
	"palace/sky_pair":["Two photographs from one night","The sleeves give the same exposure time and camera position. The photographs show different stars."],
	"palace/recurrence":["The championship date","Sylvia compared the pattern on the engraved plates with the stars. She expects it to return during the championship."],
	"palace/histories":["Three histories","Dorian has three incompatible accounts dated to the same day. Consider the available preparations at the Counting Room or at the final table."],
	"town/offshore_bearing":["The offshore light","The crew went out to look for an extra light and missed the morning watch. The lighthouse log gives the bearing from shore."],
	"len/return":["Len’s note from Nell’s","Len asks you to keep both his account and Nell’s. They remember the intervening years differently."],
	"player/dream_names":["The dream after the Salon","The names on the window occurred in your dream. Keep that account apart from what you saw in the street."],
}

const JOURNAL_TOPICS := {
	"dyer/train_photograph":["night_mail","The closed line"],
	"palace/vessel":["finch_exhibition","Finch’s exhibition"],
	"len/repair_docket":["find_len","Len’s disappearance"],
	"len/fish_sheet":["find_len","Len’s disappearance"],
	"len/pipe":["find_len","Len’s disappearance"],
	"len/letter":["find_len","Len’s disappearance"],
	"june/bellwether":["find_len","Len’s disappearance"],
	"len/return":["find_len","Len’s disappearance"],
	"june/child":["june_memories","June and the two families"],
	"player/dream_names":["june_memories","June and the two families"],
	"rail/future_paper":["night_mail","The closed line"],
	"lantern/tags":["lantern_raid","The Lantern raid"],
	"town/future_signal":["observatory","Timing the observations"],
	"palace/sky_pair":["observatory","Timing the observations"],
	"palace/recurrence":["observatory","Timing the observations"],
	"palace/histories":["palace_repeat","The Palace’s second tournament"],
	"town/offshore_bearing":["tide_light","The Tide Observatory"],
}
const CLOSED_LEADS := {"len/fish_sheet":"boiler","len/pipe":"billiards","len/letter":"lock-in","june/bellwether":"jazz"}

static var registry: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/story_knowledge.json"))

static func active(game) -> bool:
	if game.Ninth.active(game): return true
	var duel: Dictionary = game.state.get("visitor_duel",{})
	return (duel.has("tide") or duel.has("annex")) and duel.paused.get("story_revision",0) == game.Ninth.REVISION

static func book(game) -> Dictionary:
	return game.Ninth.record(game).get_or_add("knowledge",{})

static func receive(game, id: String, source: String, channel: String, holder := "player", confidence := "reported", via := "", night := -1) -> bool:
	if not active(game) or not registry.has(id) or registry[id].validity == "unknowable":
		return false
	ensure_earlier_save(game)
	var records: Dictionary = book(game).get_or_add(holder,{})
	var accounts: Array = records.get_or_add(id,[])
	if accounts.any(func(account): return account.source == source and account.channel == channel and account.get("via","") == via):
		return false
	accounts.append({"source":source,"channel":channel,"confidence":confidence,"night":game.apartment().night if night < 0 else night,"via":via})
	return true

static func learned(game, id: String, holder := "player") -> bool:
	if not active(game): return false
	if not sources(game,id,holder).is_empty(): return true
	var entry: Dictionary = registry.get(id,{})
	return entry.get("before_campaign",false) and holder != "player" and holder in entry.initial_holders

static func sources(game, id: String, holder := "player") -> Array:
	if not active(game): return []
	ensure_earlier_save(game)
	var recorded: Array = book(game).get(holder,{}).get(id,[])
	if recorded.is_empty() and holder == "player" and id == "asylum/shared_body":
		return game.Asylum.book(game).get("history_accounts",{}).values()
	if not recorded.is_empty() or holder != "player" or not id.begins_with("local_file/"):
		return recorded
	var case_id := id.trim_prefix("local_file/")
	if LocalInvestigations.definitions().has(case_id):
		var case_file := LocalInvestigations.record(game,case_id)
		var accounts := []
		for step in ["account","supplement"]:
			var account: Array = case_file.get(step,[])
			if not account.is_empty():
				var channel := "signed copy" if account[0] == "Clerk’s signed copy" else "witness conversation"
				accounts.append({"source":account[0],"channel":channel,"confidence":"reported","night":account[2],"via":""})
		if not accounts.is_empty(): return accounts
	if not game.statements.cases.has(case_id): return []
	var file: Dictionary = game.statements.record(game,case_id)
	var hearing: Array = file.get("history",[])
	if not hearing.is_empty():
		return [{"source":game.statements.witness_name(game,case_id),"channel":"witness conversation","confidence":"reported","night":hearing[0].night,"via":""}]
	return []

static func scene(game, site: String, choice: String, channel: String) -> void:
	var speaker: String = game.Ninth.chapter_actor(game,site)
	var archived := channel == "tournament archive" or choice == "june_refused"
	var subjects: Array = (ABSENT_SCENES if archived else SCENES).get(site,[])
	for id: String in subjects:
		if id == "len/letter" and choice == "station_referral": continue
		if id == "palace/mara_passage" and choice == "press_mara":
			receive(game,"palace/len_at_service_door",speaker,channel)
			continue
		var source := speaker
		var confidence := "firsthand" if channel == "firsthand observation" else "reported"
		match id:
			"len/fish_sheet":
				if archived and speaker == "Kit": source = "The Palace score sheet filed with the Cellar scorer"
			"dyer/exhibition_alice","dyer/exhibition_elias": source = "%s’s account of the exhibition" % speaker
			"len/letter": source = "Len’s envelope in the Green Rail’s closed-line file" if archived else "Len’s letter, recovered by Connie Reed"
			"june/disputed_score": source = "The band’s score at the Blue Note"
			"june/scarf":
				source = "The note beside the red scarf" if archived else speaker
			"salon/water": source = "The street below the Velvet Salon"
			"june/bellwether": source = "June’s Bellwether invitation" if archived else source
			"lantern/raid": source = "Pearl Finch’s incident report" if archived else source
			"lantern/tags": source = "The launch tag attached to Pearl Finch’s report" if archived else "Hester Bloom’s launch tag"
			"palace/sky_pair":
				source = "The labelled prints at the Observatory" if archived else "Sylvia Crane and the labelled prints"
				confidence = "firsthand"
			"palace/recurrence": confidence = "interpretation"
			"palace/vessel": source = "The exhibition print and the shipyard inventory" if archived else "Marcel Finch and the shipyard inventory"
			"rail/future_paper": source = "Newspaper from the Night Mail"
			"len/rescue": source = "Your actions aboard the Night Mail"
		if id in ["len/rescue","rail/len_and_alice","salon/water","june/disputed_score"]: confidence = "firsthand"
		if id in ["june/song"]: confidence = "subjective"
		receive(game,id,source,channel,"player",confidence)
	if site == "vault" and (channel == "conversation" or game.playing_as("Dorian Quill")) and game.Ninth.dorian_has_prints(game):
		receive(game,"palace/sky_pair","Dorian Quill","independent count at the Counting Room","Dorian Quill","firsthand")
		receive(game,"palace/sky_pair","Dorian Quill","independent count at the Counting Room","player","firsthand" if game.playing_as("Dorian Quill") else "reported")
	if site == "billiards" and not archived and choice != "station_referral":
		receive(game,"len/letter","Len’s letter, recovered by Connie Reed","read at the Green Rail","Connie Reed","firsthand")
	if site == "jazz" and channel == "conversation" and june_received_copy(game):
		receive(game,"len/letter","June","shown at the Blue Note","player","firsthand")
	if site == "carriage" and not archived and channel != "previously recorded conversation":
		receive(game,"dyer/train_photograph","Enid Rusk","at the carriage door")
		receive(game,"dyer/train_photograph","The passenger’s photograph","on the Night Mail","Alice Dyer","firsthand")
	if site == "casino" and channel != "previously recorded conversation":
		if choice == "defend_dyers":
			var alice_spoke: bool = game.Ninth.exhibition_contact(game,"Alice Dyer") and learned(game,"dyer/train_photograph","Alice Dyer")
			var confidence := "firsthand" if game.Ninth.record(game).choices.get("carriage") == "save_both" else "reported"
			if alice_spoke:
				receive(game,"dyer/train_photograph","Alice Dyer","family conversation at the exhibition","player",confidence)
			if game.Ninth.exhibition_contact(game,"Ruth Dyer"):
				receive(game,"dyer/thomas","Ruth Dyer","Ruth’s account of Thomas")
				if alice_spoke:
					receive(game,"dyer/train_photograph","Alice Dyer","family conversation at the exhibition","Ruth Dyer",confidence)
				elif learned(game,"dyer/train_photograph"):
					receive(game,"dyer/train_photograph","the player","family conversation at the exhibition","Ruth Dyer")
		if choice in ["support_elias","defend_dyers"] and game.Ninth.exhibition_contact(game,"Elias Vane"):
			receive(game,"palace/elias_childhood","Elias Vane","Elias’s account at the exhibition")
	if archived: return
	if choice == "support_alice":
		receive(game,"dyer/exhibition_alice","Alice Dyer’s dock slip","inspected record","player","corroborated")
	if choice == "hear_elias":
		receive(game,"dyer/exhibition_elias","The scorer’s signed result","inspected record","player","competing")
	if choice == "mark_score": receive(game,"june/disputed_score","Your part at the Blue Note","marked score","player","firsthand")
	if choice == "ask_june": receive(game,"rail/rescue_plan","June",channel)

static func society(game, district: int) -> void:
	for id: String in SOCIETY.get(str(district),[]):
		receive(game,id,game.Ninth.SOCIETIES[district][0],"private briefing")

const ASH_TIP := "ash/recruitment/player/Ren Navarro"

static func ash_tip(game) -> Dictionary:
	return game.Ninth.record(game).get("knowledge_dispatches",{}).get(ASH_TIP,{})

static func ren_accepts_tip(game) -> bool:
	return game.patron_available("Ren Navarro") and not game.Social.refuses(game,"Ren Navarro") and not game.Household.distant(game,"Ren Navarro")

static func queue(game, id: String, sender: String, recipient: String, channel: String) -> bool:
	if [sender,recipient,channel] not in ROUTES.get(id,[]): return false
	if not learned(game,id,sender) or (not game.patron_available(recipient) and not game.playing_as(recipient)): return false
	if sender != "player" and not game.patron_available(sender) and not game.playing_as(sender): return false
	var plot: Dictionary = game.Ninth.record(game)
	var key := "%s/%s/%s" % [id,sender,recipient]
	var outgoing: Dictionary = plot.get_or_add("knowledge_dispatches",{})
	if outgoing.has(key) and not (key == ASH_TIP and outgoing[key].state == "undelivered"): return false
	var original := sources(game,id,sender)
	var source: String = original[0].source if not original.is_empty() else registry[id].source
	var origin: String = original[0].get("via","") if not original.is_empty() else ""
	outgoing[key] = {"id":id,"source":source,"origin":origin,"sender":sender,"recipient":recipient,"channel":channel,"night":int(game.apartment().night)+1,"state":"pending"}
	return true

static func deliver_salon_invitation(game) -> void:
	var plot: Dictionary = game.Ninth.record(game)
	var key: String = "ninth_salon_invitation_"+game.state.color
	var mail: Dictionary = game.apartment().mail
	if mail.has(key) or plot.choices.has("salon"): return
	var chapters := ["speakeasy","jazz","carriage"]
	if not chapters.all(func(site): return plot.choices.has(site)): return
	var last_chapter := 0
	for site in chapters:
		last_chapter = maxi(last_chapter,int(plot.get("chapter_nights",{}).get(site,0)))
	if game.apartment().night <= last_chapter: return
	if not game.Ninth.june_willing(game):
		mail[key] = ["Fixture secretary · The Velvet Salon","The Velvet Salon has your name on the public draw. Come through the front entrance on a fixture night and give the scorer your name. The first tables are by the windows."]
		return
	# Older careers only recorded who held the step when both passengers came home.
	if plot.get("train_support","") == "june" and not learned(game,"len/rescue","June"):
		receive(game,"len/rescue","June helped both passengers off the train","at the outside door","June","firsthand")
	var at_door := sources(game,"len/rescue","June").any(func(account): return account.channel == "at the outside door" and account.confidence == "firsthand")
	var news: String
	match plot.choices.carriage:
		"save_both":
			news = "Len held my sleeve all the way down the steps. By the time I could turn round, Alice was down too." if at_door else "I went to the station when they put up the list. Alice and Len are both down as having come home."
		"save_len":
			news = "I gave Len my arm at the outside door. He was still holding that bit of paper. I saw the notice for Alice’s inquest on the board this morning." if at_door else "Len’s name is on the arrivals sheet. I read the notice of Alice’s inquest on the way out. It hardly seems right to ask Len to dance."
		"save_alice":
			news = "Alice got her foot on the outside step. I held the door till she was down. I checked the list afterwards. Still no entry for Len." if at_door else "The station clerk let me see the arrivals sheet. Alice got home. There’s no entry for Len. I’d like to know the last place you saw him."
		"leave_train":
			news = "I held the door till you were on the platform. Neither Len nor Alice came through it. The porter had to ask me twice to let go." if at_door else "I waited while the clerk read the names of the passengers who got home. I asked him to read them again. Neither Len nor Alice was on his sheet."
		_: return
	if not at_door:
		receive(game,"len/rescue","The station arrivals sheet","station report","June","reported")

	var standing: int = game.relationship_value("June")
	var invitation := "Come to the Velvet Salon for the public fixture. Find me by the piano after the game. I’ve something of Len’s I’d like to show you."
	if standing >= 8:
		invitation = "Come to the Velvet Salon when the tables are out. I’ve saved you the chair beside the piano. Stay after the last game, will you? I’d like to show you something of Len’s before everyone piles in for the dancing."
	elif standing <= 3:
		invitation = "You’re drawn to play at the Velvet Salon. If you want to talk afterwards, I’ll be on the floor with the scorer. I’d sooner keep it there."
	mail[key] = ["June · The Velvet Salon",news+" "+invitation+" — June"]

static func deliver(game) -> void:
	deliver_salon_invitation(game)
	for dispatch: Dictionary in game.Ninth.record(game).get("knowledge_dispatches",{}).values():
		if dispatch.state != "pending" or dispatch.night > game.apartment().night: continue
		var tip: bool = dispatch.id == "ash/recruitment" and dispatch.recipient == "Ren Navarro"
		if tip and not ren_accepts_tip(game):
			dispatch.state = "undelivered"
			var returned := "ninth_tip_"+str(game.state.color)
			game.apartment().mail[returned] = ["Gazette mailroom · Envelope returned","The clerk has sent your envelope back. The seal over the flap is intact. Across the address someone has pencilled ‘For the sender. No receipt.’"]
			game.apartment().read.erase(returned)
			continue
		var player_recipient: bool = game.playing_as(dispatch.recipient)
		if (not game.patron_available(dispatch.recipient) and not player_recipient) or (dispatch.channel == "staff conversation" and not game.patron_available(dispatch.sender)):
			dispatch.state = "undelivered"
			continue
		var source: String = dispatch.get("source",registry[dispatch.id].source)
		var via: String = dispatch.sender
		if not dispatch.get("origin","").is_empty(): via = dispatch.origin + " → " + via
		var physical_record: bool = (dispatch.id == "town/future_signal" and dispatch.channel == "private copy") or (dispatch.id == "palace/sky_pair" and dispatch.channel == "authorised copies")
		var confidence := "firsthand" if physical_record else "reported"
		receive(game,dispatch.id,source,dispatch.channel,dispatch.recipient,confidence,via)
		if player_recipient: receive(game,dispatch.id,source,dispatch.channel,"player",confidence,via)
		dispatch.state = "delivered"
		if tip:
			var plot: Dictionary = game.Ninth.record(game)
			# Earlier saves committed the decision and paid Ren's trust at posting.
			if not plot.has("ash"):
				plot.ash = "expose"
				game.change_relationship("Ren Navarro",2)
			var reply := "ninth_tip_"+str(game.state.color)
			game.apartment().mail[reply] = ["Ren Navarro · Personal and confidential","I have the copy you sent. My editor won’t see your name. Before I print what Ash asks of his recruits, I’ll need to hear it from somebody else who got one of those envelopes. Keep the original somewhere dry. — Ren"]
			game.apartment().read.erase(reply)
		if dispatch.id == "rumour/player_launch" and dispatch.recipient == "Lionel Ash" and learned(game,"lantern/tags"):
			receive(game,dispatch.id,"Railway shift check","checked by Lionel","Lionel Ash","refuted")
			receive(game,dispatch.id,"Railway shift check","staff correction","Otto Pines","refuted","Lionel Ash")
			game.apartment().mail["ninth_otto_"+game.state.color] = ["Otto Pines · The train story","Lionel asked one of the early-shift men. No freight ran that night. Pearl says the bag had a launch tag. If you didn’t want to tell me, I’d have let it go."]
			game.change_relationship("Otto Pines",-1)
		if dispatch.id == "len/letter" and dispatch.recipient == "Nell":
			if not dispatch.get("affinity_awarded",false): game.change_relationship("Nell",1)
			game.apartment().mail["ninth_len_"+game.state.color] = ["Nell · Len’s letter",nell_reply()]

static func nell_reply() -> String:
	return "He writes that he’s only been away a few days. I’ve been counting six years. He asks if Mara went after him. I wish I could write back and ask where he is now. Thank you for sending it. — Nell"

static func blind_door_lead(game) -> String:
	var choice: String = game.Ninth.record(game).choices.get("billiards","")
	var reason := "Len asks whether Mara followed him on the night he disappeared."
	if choice == "station_referral":
		reason = "The porters’ supper book names Mara. She fed the search party after Len vanished."
	if game.playing_as("Mara"): return reason+" Play the Blind Door title to recall your shift at the Palace."
	if not game.Ninth.chapter_actor_willing(game,"Mara"):
		return reason+" After the Blind Door title game, check the kitchen records. Mara is unavailable to speak with you."
	return reason+" After the Blind Door title game, ask Mara what she remembers of that night."

static func june_received_copy(game) -> bool:
	return sources(game,"len/letter","June").any(func(account): return account.channel == "Connie’s private letter")

static func blue_note_account(game) -> String:
	var plot: Dictionary = game.Ninth.record(game)
	var choice: String = plot.choices.jazz
	var note: String = plot.get("scene_notes",{}).get("jazz","")
	if note.is_empty() or note == game.Ninth.SCENES.jazz.lead or choice == "leave_june":
		note = game.Ninth.outcome(game,"jazz",choice)
	if sources(game,"len/letter").any(func(row): return row.channel == "shown at the Blue Note"):
		note = "June showed you the copy Connie sent her. "+note
	return note

static func blue_note_lead(game) -> String:
	var choices: Dictionary = game.Ninth.record(game).choices
	var reason: String
	match choices.get("lock-in",""):
		"read_kitchen_record": reason = "The invitation filed with the kitchen rota gives June’s address at the Blue Note."
		"use_letter":
			reason = "You sent June a private copy of Len’s letter at the address Mara gave you." if game.playing_as("Connie Reed") else "Mara gave you June’s address at the Blue Note so Connie could send her a copy of Len’s letter."
		"protect_staff": reason = "Mara said June kept searching after the flood. She wrote June’s Blue Note address inside your invitation."
		_: reason = "Mara gave you June’s Blue Note address when you asked about Len."
	if game.playing_as("Mara"): reason = "You remember following Len below the Palace kitchen. June kept searching after the flood and plays at the Blue Note."
	if choices.has("jazz"): return reason
	if game.playing_as("June"): return "Your band plays at the Blue Note. Play the Bellwether fixture and return to the piano after the title."
	if not game.Ninth.june_willing(game): return reason+" Play the Bellwether fixture. The band leaves its score on the stand after the set."
	return reason+" Play the Bellwether circuit and speak to June after the Blue Note title."

static func lantern_tag_account(game) -> String:
	var accounts := sources(game,"lantern/tags")
	if accounts.is_empty(): return ""
	match accounts[0].channel:
		"followed the raiders": return "You watched the raiders take a launch. The harbour register names Captain Silas Key. It gives no order for the raid."
		"tournament archive": return "Pearl’s incident report includes the tag recovered from the raiders’ bag. It identifies a launch signed out to Silas Key. The report gives no order for the raid."
	return JOURNAL["lantern/tags"][1]

static func rail_letter_account(game) -> String:
	var plot: Dictionary = game.Ninth.record(game)
	var choice: String = plot.choices.get("billiards","")
	if choice not in ["keep_letter","share_letter","station_referral"]:
		return "Len asks Nell whether Mara came after him."
	var filed: String = plot.get("scene_notes",{}).get("billiards","")
	if filed.is_empty() or filed == game.Ninth.SCENES.billiards.lead:
		return game.Ninth.outcome(game,"billiards",choice)
	return filed

static func nell_conversation_note(game) -> String:
	match game.Ninth.record(game).get("letter_conversations",{}).get("Nell",-1):
		0: return "Nell recognised the gap in the N where Len always lifts his pen."
		1: return "You gave Nell a minute to herself. She was trying to think how she would start a letter back to Len."
	return ""

static func nell_letter_update(game) -> String:
	var plot: Dictionary = game.Ninth.record(game)
	if plot.choices.get("billiards") != "share_letter": return ""
	var key: String = "ninth_len_"+game.state.color
	if game.apartment().read.has(key): return "Nell wrote back. She has counted six years since Len disappeared."
	if game.apartment().mail.has(key): return "A reply from Nell is waiting in apartment Post."
	var dispatch: Dictionary = plot.get("knowledge_dispatches",{}).get("len/letter/player/Nell",{})
	if dispatch.get("state") == "undelivered": return "The letter could not be delivered to Nell."
	return "You haven’t heard back yet."

static func record_alice_letter(game, letter: Array, night: int) -> void:
	if letter.size() >= 2 and ALICE_PHOTO_POSTSCRIPT in str(letter[1]):
		receive(game,"dyer/train_photograph","Alice Dyer","letter from the docks","player","reported","",night)

static func read_letter(game, address: String) -> void:
	if not game.Ninth.active(game) or not game.apartment().mail.has(address): return
	var suffix: String = "_"+game.state.color
	var key := address.trim_suffix(suffix)
	if address == "asylum_gallery": receive(game,"asylum/gallery","Your sponsoring proprietor","gallery invitation")
	if address == "ash_candidate": receive(game,"ash/recruitment","Ash correspondence","personal invitation")
	if address == "tide_egg": receive(game,"tide/approach","The assembled Fabergé egg","appointment letter")
	if address == "night_dispensary" and game.Asylum.turned(game): receive(game,"asylum/blood","Ward Seven","private letter")
	if key == address: return
	match key:
		"ninth_alice": record_alice_letter(game,game.apartment().mail[address],game.apartment().night)
		"ninth_len_return": receive(game,"len/return","Len","letter")
		"ninth_dream": receive(game,"player/dream_names","Your notebook","dream","player","subjective")
		"ninth_press": receive(game,"rumour/palace_funding","Ren Navarro","letter")

static func read_edition(game, id: String, official_result: Dictionary) -> bool:
	if not game.Ninth.active(game): return false
	var edition := id.get_slice("/",0)
	var current_edition: bool = game.Ninth.edition_key(game,edition) == id
	if current_edition and edition == "lantern_ninth" and game.Ninth.raid_known(game):
		return receive(game,"lantern/raid","Hester Bloom, quoted by the Harbour Gazette","news report")
	if current_edition and edition in ["ninth_exposure","ninth_research"] and game.Ninth.record(game).has("ending"):
		var kind: String = game.Ninth.record(game).get("publication","none")
		if (edition == "ninth_exposure" and kind == "human") or (edition == "ninth_research" and kind == "research"):
			return receive(game,"publication/"+kind,"Ren Navarro in the Harbour Gazette","news report")
	if str(official_result.get("id","")).begins_with("result_"+str(game.state.color)+"_"):
		return receive(game,"league/public_titles",str(official_result.headline),"news report")
	return false

static func share_published_research(game, night: int) -> void:
	var holder := "The Harbour Gazette" if game.playing_as("Ren Navarro") else "Ren Navarro"
	for id in ["palace/plates","palace/histories","palace/sky_pair"]:
		for account in sources(game,id):
			if account.get("night",0) > night: continue
			receive(game,id,account.source,"research supplied for publication",holder,"reported","player",night)
			break

static func ensure_earlier_save(game) -> void:
	var plot: Dictionary = game.Ninth.record(game)
	var version: int = plot.get("knowledge_version",0)
	if version >= 11: return
	plot.knowledge_version = 11
	var mail: Dictionary = game.apartment().mail
	var railway_key := "ninth_otto_" + str(game.state.color)
	if mail.has(railway_key):
		var letter: Array = mail[railway_key]
		letter[1] = str(letter[1]).replace("Lionel checked with his brother.","Lionel asked one of the early-shift men.")
	if version == 10: return
	if plot.choices.get("lock-in","") == "press_mara":
		var player: Dictionary = book(game).get("player",{})
		var passage: Array = player.get("palace/mara_passage",[])
		for account in passage.duplicate():
			if account.source != "Mara" or account.channel not in ["conversation","previously recorded conversation"]: continue
			player.get_or_add("palace/len_at_service_door",[]).append(account)
			passage.erase(account)
	if version == 9: return
	if plot.get("society_work",{}).get("5",-1) == 0 and not plot.get("bereaved_filed_copies",false):
		receive(game,"june/child","June","family accounts delivered by June","Dorian Quill","reported","June",int(plot.get("society_work_nights",{}).get("5",0)))
	var old_reversal: Dictionary = game.Ninth.COUNTING_ROOM_PLANS.plan_restoration
	var old_note: String = plot.get("scene_notes",{}).get("vault","")
	if old_note in [old_reversal.spoken,old_reversal.archive]:
		plot.original_vault_plan = "plan_restoration"
		var basis: String = game.Ninth.restoration_source(game,int(plot.get("chapter_nights",{}).get("vault",0)))
		plot.scene_notes.vault = game.Ninth.restoration_agreement(game,old_note == old_reversal.spoken,basis if basis != "" else "unknown")
	if version == 8: return
	# Copies already delivered are physical evidence. A verbal workshop report
	# retains its speaker and date even if a parcel arrived afterwards.
	for receipt in book(game).get("Dorian Quill",{}).get("palace/sky_pair",[]):
		if receipt.channel == "authorised copies": receipt.confidence = "firsthand"
	for receipt in book(game).get("Sylvia Crane",{}).get("town/future_signal",[]):
		if receipt.channel == "private copy": receipt.confidence = "firsthand"
		elif receipt.channel == "private conversation" and receipt.get("via","") == "player" and game.Ninth.sylvia_comparison(game) == "reported":
			receipt.channel = "player’s workshop account"
	for receipt in book(game).get("player",{}).get("palace/sky_pair",[]):
		if receipt.source == "Sylvia Crane" and receipt.channel == "private conversation" and not game.Ninth.sylvia_comparison(game).is_empty():
			receipt.source = "Sylvia Crane and the labelled prints"
			receipt.confidence = "firsthand"
	if plot.get("publication","") == "research":
		for receipt in book(game).get("player",{}).get("publication/research",[]):
			if receipt.channel == "publication agreement" and receipt.get("night",0) > 0:
				share_published_research(game,receipt.night)
				break
	if version == 7: return
	var alice_letter: String = "ninth_alice_"+game.state.color
	var home: Dictionary = game.apartment()
	if home.read.has(alice_letter):
		# Older post remembers which envelope was opened but has no reading date.
		record_alice_letter(game,home.mail.get(alice_letter,[]),0)
	if version == 6: return
	var records: Dictionary = book(game).get("player",{})
	for account in records.get("palace/sky_pair",[]):
		if account.source == "Sylvia Crane" and account.channel in ["conversation","tournament archive"]:
			var archived: bool = account.channel == "tournament archive"
			account.source = "The labelled prints at the Observatory" if archived else "Sylvia Crane and the labelled prints"
			account.confidence = "firsthand"
			if archived and plot.choices.get("penthouse","") in ["share_sky","study_sky","refuse_sky"]:
				# The old choices still count for earned preparations. No
				# photographer spoke or gave a courier the plates in this scene.
				plot.get_or_add("scene_notes",{})["penthouse"] = "You read the exposure times on the sleeves and compared the two prints in the Observatory archive."
				if plot.choices.penthouse == "study_sky" and records.has("cosmic/sylvia"):
					records["cosmic/sylvia"] = records["cosmic/sylvia"].filter(func(a): return not (a.source == "Sylvia Crane" and a.channel == "conversation" and a.night == account.night))
	var notes: Dictionary = plot.get("scene_notes",{})
	if notes.get("penthouse","") == "Sylvia signs the sleeve of each print before passing it to the courier. She tells Dorian which clock she used so he can check the dates for himself.":
		var parcel: Dictionary = plot.get("knowledge_dispatches",{}).get("palace/sky_pair/Sylvia Crane/Dorian Quill",{})
		notes.penthouse = "Sylvia marked the exposure times on the copies you asked her to send to Dorian."
		if not parcel.is_empty(): notes.penthouse += " She gave the sleeves to the courier."
	if version == 5: return
	for account in records.get("palace/vessel",[]):
		if account.source == "Marcel Finch":
			account.source = "The exhibition print and the shipyard inventory" if account.channel == "tournament archive" else "Marcel Finch and the shipyard inventory"
	for account in records.get("dyer/thomas",[]):
		if account.source == "Ruth Dyer and Elias Vane": account.source = "Ruth Dyer"
	for account in records.get("rail/len_and_alice",[]):
		if account.channel == "conversation" and account.source == "Enid Rusk":
			# This exact account was spoken in the old Night Mail scene. Keep
			# its date without inferring any later family conversations.
			var seen: Dictionary = account.duplicate()
			seen.channel = "at the carriage door"
			seen.confidence = "reported"
			var reports: Array = records.get_or_add("dyer/train_photograph",[])
			if not reports.any(func(row): return row.channel == seen.channel and row.source == seen.source): reports.append(seen)
			var alice: Dictionary = book(game).get_or_add("Alice Dyer",{})
			var first: Dictionary = seen.duplicate()
			first.source = "The passenger’s photograph"
			first.channel = "on the Night Mail"
			first.confidence = "firsthand"
			var firsthand: Array = alice.get_or_add("dyer/train_photograph",[])
			if not firsthand.any(func(row): return row.channel == first.channel and row.source == first.source): firsthand.append(first)
			break
	if version == 4: return
	for account in records.get("salon/water",[]):
		if account.source == "June" and account.channel in ["tournament archive","conversation","personal recollection","previously recorded conversation"]:
			account.source = "The street below the Velvet Salon"
	for account in records.get("june/scarf",[]):
		if account.source == "June" and account.channel == "tournament archive":
			account.source = "The note beside the red scarf"
	if version == 3: return
	if plot.choices.get("jazz") == "read_score":
		var player_notes: Dictionary = book(game).get_or_add("player",{})
		var song: Array = player_notes.get("june/song",[])
		var remaining := song.filter(func(a): return a.channel not in ["tournament archive","previously recorded conversation"])
		if not song.is_empty(): player_notes["june/song"] = remaining
		receive(game,"june/disputed_score","The band’s score at the Blue Note","tournament archive","player","firsthand")
	if version == 2: return
	var old_dispatch: Dictionary = plot.get("knowledge_dispatches",{}).get("len/letter/player/Nell",{})
	if not old_dispatch.is_empty(): old_dispatch.affinity_awarded = true
	if version == 1:
		var accounts: Array = book(game).get("player",{}).get("len/letter",[])
		if not accounts.is_empty() and accounts[0].channel != "tournament archive":
			receive(game,"len/letter",accounts[0].source,"read at the Green Rail","Connie Reed","firsthand")
			if plot.choices.get("lock-in") == "use_letter" and not learned(game,"len/letter","June"):
				queue(game,"len/letter","Connie Reed","June","Connie’s private letter")
		return
	for site: String in plot.choices:
		if game.Ninth.SCENES.has(site): scene(game,site,plot.choices[site],"tournament archive" if plot.choices[site] == "read_score" else "previously recorded conversation")
	for district: String in plot.societies:
		society(game,int(district))
	if plot.get("society_work",{}).has("2"):
		receive(game,"rail/return_signal","Meridian Fellowship","previously recorded private planning")
	if plot.get("ash","") in ["initiate","infiltrate"]:
		receive(game,"ash/gaps","Ash initiates","previously recorded closed meeting")
	if game.Asylum.turned(game):
		receive(game,"asylum/turned","Your turning","personal history","player","firsthand")
		receive(game,"asylum/shared_body","Both proprietors","personal history")
	for address: String in plot.get("town",{}):
		if TOWN.has(address): receive(game,TOWN[address],game.Town.host(game,address),"previously recorded visit")
	for key: String in game.apartment().read:
		read_letter(game,key)
	if plot.choices.get("billiards") == "share_letter" and game.apartment().mail.has("ninth_len_"+game.state.color):
		receive(game,"len/letter","Len’s letter, kept by Connie Reed","previously delivered letter","Nell","reported","player")
