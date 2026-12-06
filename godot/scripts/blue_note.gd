extends RefCounted

# Each reference opens one existing private table. Its stake and public district access still apply.
const ROUTES := {
	"warn": {
	  "contact": "Marnie Flint",
	  "district": 2,
	  "scene": "Marnie turns the claim ticket over. ‘Lenox Pike, remember? Say I sent you. He owes me one thing done quietly.’",
	  "action": "Give Pike Marnie’s name",
	  "outcome": "Pike recognises the handwriting. He brings the case round the side so Marnie needn’t sign another book.",
	  "letter": "I told the chart-room steward who kept my name out of the porter’s book. There’s a chair for you."
	},
	"report": {
	  "contact": "the Boiler Room porter",
	  "district": 1,
	  "scene": "Marnie draws her hand away. ‘You gave my name to the porter. Ask him.’ His signed carbon lists every parcel seized with the false passes.",
	  "action": "Present the porter’s carbon",
	  "outcome": "The porter checks the inventory, releases the case and keeps his carbon. Marnie watches from the stairs.",
	  "letter": "You brought the paperwork back. I’ve signed you onto the Executive Lounge list in my own hand."
	},
	"follow": {
	  "contact": "Leon Bellamy",
	  "district": 3,
	  "scene": "You recognise Hatch Four from your walk. Leon unpins his union card. ‘Take me with you. A number tells you where my horn is. It doesn’t tell the clerk it’s mine.’",
	  "action": "Take Leon and his union card",
	  "outcome": "At Hatch Four the clerk matches Leon’s photograph to his face. Leon opens the case himself and plays the first three notes on the platform.",
	  "letter": "I get a guest seat at the Archive Vault on band nights. I’ve given them your name."
	},
	"new": {
	  "contact": "Pearl Moss",
	  "district": 4,
	  "scene": "Leon shows you a call sheet with a grease mark where the parcels number ought to be. Pearl, the bandleader, remembers posting the insurance declaration. Her copy carries the horn’s serial number.",
	  "action": "Ask Pearl to identify the horn",
	  "outcome": "Pearl reads out the serial number through the grille. The clerk finds it beneath the bell and hands Leon his case.",
	  "letter": "I stood for Leon and I’ll stand for you. Show the Underfloor Room steward this letter when you reach the district."
	}
}

const LEON_ACCOUNT := "The handle tore last week. I mended it with a piece of pale cord you can see from across the room. My ticket says H4. Lenox Pike has it at the parcels window. I need it for the second set or Pearl will have to replace my part."
const OTTO_ACCOUNT := "I watched the porter bring two black cases up together. One had white string round the handle. Both labels said H4. He told me that meant Hatch Four, so I sent the pair to the same window."
const OTTO_GUARDED := "There were two black cases by the bar. Both tags said H4 and one handle was tied with pale cord. That’s all you can put down in my name. I never opened either one."
const BESS_ACCOUNT := "I carried the carrier’s tea and heard him say both cases were for Hatch Four. The one with the white cord was nearest my tray. Pass him my cup if you go to the window. He never had time to drink it."
const DOCKET_ACCOUNT := "The carrier’s signed docket says ‘Hatch Four · two black instrument cases’. The porter wrote ‘pale cord’ in the first row and left the second row blank."
const CLERK_FIRST := "H4 is what I can see on your ticket. It ought to tell me which case to fetch. I’ve a second band claiming the same thing. If I hand one out to the wrong man, I have to pay for it."
const CLERK_AMENDMENT := "The carrier’s H is for hatch. I was reading it as a case number because last week’s forms didn’t carry a letter. Here’s the separate insurance line. Bellamy, L. One trumpet, serial 327. There’s a cord repair in the parcel remarks. If you want to check my copy you can read the brass under the bell through the grille."
const HORN_OBSERVATION := "Pike raises both lids without moving the cases. The one with the pale cord has 327 stamped under the bell. The second one reads 916."
const QUESTIONS := [
	["Whose case has the cord repair?",["The other band’s player.","Pearl’s, because she booked the band.","Leon Bellamy’s."],2],
	["What held up the release?",["The clerk read the shared hatch code as a case number.","Leon owed a storage charge.","Otto put the case on the wrong train."],0],
	["Which record belongs to the instrument itself?",["Leon’s band ticket.","The serial number on the insurance line and under the bell.","The H4 labels on the cases."],1]
]
const DISPOSITIONS := {
	"quiet":"Ask for a signed release without making a complaint.",
	"public":"Put your findings in the station complaints book.",
	"leave":"Leave the case with the clerk and give Leon your notes."
}

static func inquiry_active(game) -> bool:
	return game.Ninth.active(game) and book(game).get("inquiry_version",0) == 1

static func delivery_source(game) -> String:
	for actor in ["Otto Reed","Bess Snow"]:
		if not game.Social.refuses(game,actor) and game.at_night_post(actor,"jazz"): return actor
	return ""

static func discussion(game,actor: String) -> bool:
	var job := book(game)
	return inquiry_active(game) and game.venue().id == "jazz" and not game.match_in_progress() and not job.has("recovered") and not job.has("request_closed") and not job.has("otto") and actor == delivery_source(game)

static func take_account(game, actor: String, amendment := false) -> String:
	var job := book(game)
	if not inquiry_active(game) or game.venue().id != "jazz" or game.match_in_progress() or job.has("recovered") or job.has("request_closed"): return ""
	var field := ""
	var copy := ""
	if discussion(game,actor):
		field = "otto"
		copy = BESS_ACCOUNT if actor == "Bess Snow" else (OTTO_ACCOUNT if game.relationship_value(actor) >= 5 else OTTO_GUARDED)
	elif actor == "Carrier’s docket" and job.has("clerk") and delivery_source(game).is_empty():
		field = "otto"
		copy = DOCKET_ACCOUNT
	elif actor == "Lenox Pike":
		if not job.get("at_hatch",false): return ""
		if amendment and job.has("otto") and job.has("clerk"):
			field = "amendment"
			copy = CLERK_AMENDMENT
		elif not amendment:
			field = "clerk"
			copy = CLERK_FIRST
	if field.is_empty() or job.has(field): return ""
	job[field] = copy
	if field == "otto": job.delivery_witness = actor
	if game.save() == OK: return copy
	job.erase(field)
	if field == "otto": job.erase("delivery_witness")
	game.capture_snapshot()
	return ""

static func account_notes(game) -> Array:
	var job := book(game)
	if not inquiry_active(game): return []
	var notes := [["Leon Bellamy · First account",job.get("leon",LEON_ACCOUNT)]]
	if job.has("clerk"): notes.append(["Lenox Pike · First account",job.clerk])
	if job.has("otto"): notes.append([str(job.get("delivery_witness","Otto Reed"))+" · Arrival at the bar",job.otto])
	if job.has("amendment"): notes.append(["Lenox Pike · Amendment and insurance line",job.amendment])
	if job.has("stamps"): notes.append(["What I saw at the parcels window",job.stamps])
	if job.has("findings"):
		var answers := PackedStringArray()
		for i in QUESTIONS.size(): answers.append(QUESTIONS[i][1][job.findings[i]])
		notes.append(["What you reported","\n".join(answers)])
		notes.append(["How you filed it",DISPOSITIONS[job.disposition]])
		notes.append(["What happened next",job.finding_result])
	return notes

static func inspect_horns(game) -> String:
	var job := book(game)
	if not inquiry_active(game) or game.venue().id != "jazz" or game.match_in_progress() or not job.has("amendment") or job.has("recovered") or job.has("request_closed"): return ""
	if job.has("stamps"): return job.stamps
	job.stamps = HORN_OBSERVATION
	if game.save() == OK: return HORN_OBSERVATION
	job.erase("stamps")
	game.capture_snapshot()
	return ""

static func file_findings(game, findings: Array, choice: String) -> bool:
	var job := book(game)
	if not inquiry_active(game) or game.venue().id != "jazz" or game.match_in_progress() or not job.has("clerk") or not job.has("otto") or job.has("recovered") or job.has("request_closed") or not DISPOSITIONS.has(choice) or findings.size() != QUESTIONS.size():
		return false
	var accuracy := 0
	for i in QUESTIONS.size():
		if not findings[i] is int or findings[i] < 0 or findings[i] >= QUESTIONS[i][1].size(): return false
		if findings[i] == QUESTIONS[i][2] and (i != 2 or job.has("stamps")): accuracy += 1
	var previous := job.duplicate(true)
	var prior_relationships: Dictionary = game.apartment().get("relationships",{}).duplicate(true)
	var collection: Dictionary = game.progress(game.state.color)
	var balance: int = collection.credits
	var recovered: bool = findings[0] == 2 and findings[2] == 1 and job.has("stamps") and choice != "leave"
	job.merge({"recovered":recovered,"findings":findings.duplicate(),"disposition":choice,"accuracy":accuracy,
		"night":game.apartment().night,"color":game.state.color,"bonus":game.credit_reward(accuracy*2)},true)
	if choice == "leave":
		job.finding_result = "Pike locks both cases away. Leon folds your notes into his band ticket and tells Pearl to put the pianist on for the second set."
	elif not recovered:
		job.finding_result = "Pike won’t sign out a case on that account. Leon misses the second set. Pearl asks him to come back tomorrow when he can bring his own trumpet."
	elif choice == "public":
		job.finding_result = "Pike matches number 327 and hands the horn to Leon. He rules a separate box on the new labels for a case number, and writes your name in the complaints book."
	else:
		job.finding_result = "Pike matches number 327 and hands the horn to Leon. He writes the release beneath the amended entry. Leon can make the second set."
	if choice == "public" and findings[1] == 2:
		job.finding_result += " The district office put Otto’s name in the complaint. He stopped keeping unclaimed cases behind the bar."
		job.otto_named = true
		game.change_relationship("Otto Reed",-2)
	if recovered: game.award_relationship_stage("Leon Bellamy")
	collection.credits += int(job.bonus)
	if game.save() == OK: return true
	job.clear()
	job.merge(previous,true)
	game.apartment().relationships = prior_relationships
	collection.credits = balance
	game.capture_snapshot()
	return false

static func book(game) -> Dictionary:
	return game.apartment().get_or_add("blue_note",{})

static func bess_boundary(game) -> String:
	if not game.Ninth.active(game): return ""
	for id in ["iona","maris"]:
		for circuit: Dictionary in game.profile.get("colors",{}).values():
			var file: Dictionary = circuit.get("circuit_file",{}).get("investigation/"+id,{})
			if file.get("blamed","") == "Bess Snow": return id
	return ""

static func coat_return(game) -> String:
	var record: Dictionary = game.Asylum.book(game)
	if int(game.apartment().night) <= int(record.get("commission_night",0)): return ""
	match record.get("coat",""):
		"jeanette": return "She went round to the stage door herself. She put violets where the coat had been. The woman who brought the coat down never asked where to send a card."
		"therese": return "They brought it here on the work delivery. My sister got it from me after shift. The receipt had the Blue Note on it. Nobody wrote down where she lives."
	return ""

static func odette_booking(game) -> String:
	var file: Dictionary = game.LocalInvestigations.record(game,"ren")
	if not file.has("filing") or game.apartment().night <= file.filing.night: return ""
	if file.filing.disposition == 2:
		return "I’ve packed the proof beside my music. On the road I’ll tell them my name before I start the tune. Here I can wait till I’ve seen my name on the bill."
	if not file.correction:
		return "I’ve put another number in the set. If the committee wants ‘The Last Lamp’, they can write to me and say whose name they’re putting over it."
	if file.filing.disposition == 1:
		return "The fee came through. I put it towards the next trip. They know how to reach me if they want to print the music under my name."
	return "I used part of the fee to book a room with a piano off the quay. I took the corrected programme to the woman who rents it. She put my name down exactly as it was."

static func piano_booking(game) -> Dictionary:
	return game.apartment().get("otto_piano",{})

static func piano_topic(game) -> String:
	if not game.Ninth.active(game) or game.match_in_progress() or game.venue().id != "jazz" or not game.at_night_post("Otto Reed","jazz") or game.Social.refuses(game,"Otto Reed") or game.Household.distant(game,"Otto Reed"): return ""
	var booking := piano_booking(game)
	if booking.has("played"): return "Ask Otto how the paid number went."
	if booking.has("asked"):
		if int(game.apartment().night) > int(booking.asked) and game.Week.weekday(game.apartment().night) == 3:
			return "Listen to Otto’s paid number."
		return "Ask when Otto is playing."
	if game.relationship_value("Otto Reed") >= 7 and game.relationship_record("Otto Reed").get("weekly_answers",{}).size() >= 2:
		return "Ask Otto what would get him back to the piano."
	return ""

static func piano_conversation(game) -> String:
	var topic := piano_topic(game)
	if topic.is_empty(): return ""
	var booking := piano_booking(game)
	if booking.has("played"):
		return "I earned enough for the tram home. I walked instead. All week I’d been thinking about the right way to end it and at the end June held up two fingers for another chorus."
	var booked := booking.has("asked")
	if booked and (int(game.apartment().night) <= int(booking.asked) or game.Week.weekday(game.apartment().night) != 3):
		return "Thursday, at the Blue Note. One number on the bill. If you miss the first one, they said I could keep the Thursday slot while the pianist has her supper."
	var home: Dictionary = game.apartment()
	var field := "played" if booked else "asked"
	home.otto_piano = booking.merged({field:game.apartment().night},true)
	if game.save() != OK:
		if booking.is_empty(): home.erase("otto_piano")
		else: home.otto_piano = booking
		game.capture_snapshot()
		return ""
	if booked: return "June sets the fee beside the piano where Otto can see it. He misses the first change and keeps playing. She doesn’t turn the page until he lifts his hand. At the end he folds the money inside a request slip marked with his own name."
	return "June offered me Thursday while she has her supper. I told her what I’d take for one number. She put it in the book without asking what I was going to play. Come on another Thursday if you want to hear what I chose."

static func livelihood(game) -> String:
	var job := book(game)
	if not job.has("recovered") or int(game.apartment().night) <= int(job.get("night",0)): return ""
	if not job.recovered:
		if job.get("otto_named",false):
			return "Otto won’t keep the band’s cases behind the bar any more. I can’t blame him. I borrowed a cornet for Friday. Pearl has me on the late set, which is enough to keep my room for another week."
		return "Pearl put me back on the late set. I borrowed a cornet with a valve that sticks in the cold. I warm it under my coat on the walk here. It’ll do till I can pay for a horn of my own."
	if job.get("disposition","") == "public":
		return "I booked Friday. I took my own horn and got Pike to put its number on the receipt before I let go of the handle. He has a space on the form for it now."
	return "I booked Friday. The first thing I did with the full fee was put a deposit on a spare horn. The lad at the shop says I can leave it there till I need it. I’m not losing another set to a bit of paper."

static func begin(game) -> void:
	if game.story_available() and game.venue().id == "jazz" and not book(game).has("request_closed"):
		var path: String = game.Evening.book(game).get("choice","new")
		var job := book(game)
		if job.has("route"): return
		job.route = path if ROUTES.has(path) else "new"
		if game.Ninth.active(game):
			job.inquiry_version = 1
			job.leon = LEON_ACCOUNT
		if game.save() == OK: return
		job.erase("route")
		job.erase("inquiry_version")
		job.erase("leon")
		game.capture_snapshot()

static func resolve(game, recover: bool) -> bool:
	if not game.story_available() or game.venue().id != "jazz" or book(game).has("request_closed"): return false
	begin(game)
	var job := book(game)
	if inquiry_active(game) or job.has("recovered") or not job.get("at_hatch",false): return false
	job.recovered = recover
	if recover: game.award_relationship_stage("Leon Bellamy")
	job.night = game.apartment().night
	job.color = game.state.color
	return true

static func file_return(game) -> void:
	var job := book(game)
	if not job.has("recovered") or game.apartment().mail.has("blue_programme"): return
	var line := "Pearl circled the second set in violet pencil. Leon played every bar." if job.recovered else "Pearl crossed the brass parts off the programme. Leon kept time with a spoon for the shortened set."
	if job.has("finding_result"): line = job.finding_result
	game.Tide.note(game,"blue_programme","Blue Note · Tonight’s programme",line + (" Rest, then check your post for a reference." if job.recovered else ""))

static func deliver_reference(game) -> void:
	var job := book(game)
	if not job.get("recovered",false) or not game.apartment().mail.has("blue_programme") or game.apartment().mail.has("band_reference") or game.apartment().night <= job.night: return
	var route: Dictionary = ROUTES[job.route]
	game.Tide.note(game,"band_reference",str(route.contact)+" · Letter of introduction",route.letter+" Bring the usual stake. The letter is for the "+game.color(job.color).name+" circuit.")

static func honour_reference(game) -> void:
	var job := book(game)
	if not game.apartment().mail.has("band_reference") or job.get("filed",false): return
	var room: Dictionary = game.circuit_room(ROUTES[job.route].district,job.color)
	room.invited = true
	job.filed = true

static func inquiry_objective(game) -> String:
	var job := book(game)
	if not job.has("clerk"): return "At the Blue Note bar, go to the parcels window and ask Lenox Pike why he’s holding the trumpet."
	if not job.has("otto"):
		var witness := delivery_source(game)
		if witness.is_empty(): return "Ask Lenox Pike for the carrier’s docket at the parcels window. The bar staff aren’t available to help."
		return "Ask Bess Snow, the Blue Note server, what the carrier brought in. Otto isn’t available to help." if witness == "Bess Snow" else "Ask Otto Reed at the Blue Note bar what the carrier brought in."
	if not job.has("amendment"):
		return "Show Lenox Pike the two entries on the carrier’s docket." if job.delivery_witness == "Carrier’s docket" else "Take %s’s account to Lenox Pike at the parcels window. Ask why two cases carried H4. You can file your findings there." % job.get("delivery_witness","Otto Reed")
	if not job.has("stamps"): return "Ask Lenox Pike to open both cases at the parcels window so you can check the serial number under each bell."
	return "Give Lenox Pike your account at the parcels window and tell him whether to enter a public complaint or sign the case out quietly."

static func journal(game) -> String:
	var job := book(game)
	if job.has("request_closed") or not job.has("route"): return game.Requests.local_journal(game,"leon")
	if not job.has("recovered"):
		if game.story_available() and not game.venue_reached("jazz"):
			for level in range(1,game.LEVELS+1):
				if game.venue_at(level).id == "jazz": return "Leon’s trumpet · The Blue Note opens at table %d on this circuit. Ask for Leon at the bar when you reach it." % level
		if inquiry_active(game):
			return "Leon says his case arrived at the Blue Note but the parcels clerk will not release it.\n"+inquiry_objective(game)
		if job.get("at_hatch",false):
			return str(ROUTES[job.route].scene)+"\nReturn to the parcels window beside the Blue Note bar and speak to the clerk about the trumpet."
		return "Leon’s trumpet came in with the afternoon parcels. The clerk won’t hand it over on a band ticket. At the Blue Note bar, go to the parcels window with Leon before the second set."
	if not job.recovered: return job.get("finding_result","Blue Note programme · Pearl crossed out the brass parts. Leon kept time with a spoon.")
	if not game.apartment().mail.has("band_reference"): return str(job.get("finding_result",ROUTES[job.route].outcome))+" Leon played the second set. Rest at the apartment, then check Post for the letter of introduction."
	var route: Dictionary = ROUTES[job.route]
	if not job.get("filed",false): return "Leon’s reference · Open Post and read %s’s letter of introduction." % route.contact
	var district: int = route.district
	var room: String = game.Circuit.ROOMS[district][0]
	var deck: String = game.color(job.color).name
	if game.circuit_room(district,job.color).wins > 0: return "Filed · You played and won at %s on the %s circuit. Leon’s reference remains on the guest list." % [room,deck]
	if game.state.color != job.color: return "Leon’s reference is filed at %s on the %s circuit. Select that deck from your portrait at the apartment to use it." % [room,deck]
	if not game.circuit_access(district):
		return "Leon’s reference is filed at %s. Its district opens at table %d on the %s circuit." % [room,game.statements.opening_level(game,district),deck]
	return "%s put your name on the guest list after you recovered Leon’s horn. %s Enter %s for %d credits." % [route.contact,game.private_room_directions(district),room,game.private_terms(district).due]

static func travel_line(game, outbound: bool, trips: int) -> String:
	var job := book(game)
	if not outbound and job.has("recovered") and not game.apartment().mail.has("blue_programme"):
		if job.recovered: return "Leon sets his case on the seat beside you. His fingers keep playing the encore on the leather lid." if trips == 0 else "The latch clicks as the tram rounds the bend. Leon steadies the case with his shoe."
		return "The seat beside you is empty. Through the open club door you hear Pearl counting the shortened set for piano and drums."
	if trips > 0: return ["Two tram conductors trade the sports edition through their open windows.","A woman in evening gloves taps out the Blue Note’s interval tune on the fare box."][trips%2]
	if not outbound: return "The conductor punches the last two tickets. Behind you, the Blue Note doorman draws the velvet curtain across the light."
	if game.Evening.book(game).has("final"):
		return "A schoolgirl moves a brass button back onto the tram seat. ‘Grandad, that’s the two of spades. Give it back to Finch.’ He solemnly pays her one point."
	return "A girl and her grandfather keep score on the tram seat with coat buttons. Each time the tram takes a corner they disagree about the count."

# Use only special-card and sweep points directly attributable to this capture.
static func observe_capture(game, move: Dictionary, swept: bool) -> void:
	var state: Dictionary = game.state
	if state.count != 1 or not state.players[1].has("boss_id") or state.get("practice",false) or not game.story_available(): return
	var weight := int(swept and state.sweep_scoring)
	for card in [move.card]+game.Rules.cards_in(move.items): weight += game.Rules.special(card)
	if weight <= int(state.get("wire_play",{}).get("points",0)): return
	var taken := PackedStringArray()
	for item in move.items: taken.append(game.Rules.build_label(item) if item.has("cards") else game.Rules.card_name(item))
	state.wire_play = {"card":game.Rules.card_name(move.card),"taken":", ".join(taken),"points":weight}

static func record_result(game, won: bool) -> void:
	var state: Dictionary = game.state
	if state.count != 1 or not state.players[1].has("boss_id") or state.get("debug",false) or state.get("practice",false) or state.level <= game.progress(state.color).cleared: return
	var home: Dictionary = game.apartment()
	if home.has("upset_wire"): return
	var opponent: Dictionary = state.players[1]
	var player: Dictionary = state.players[0]
	var meetings: Dictionary = game.progress(state.color).get_or_add("wire_defeats",{})
	var key: String = game.venue().id+"/"+opponent.name
	if not won:
		if opponent.points > player.points: meetings[key] = true
		return
	var capture: Dictionary = state.get("wire_play",{})
	var margin: int = player.points-opponent.points
	if not meetings.has(key) or capture.get("points",0) < margin or margin <= 0: return
	var who: String = player.name if player.name != "You" else "the harbour newcomer"
	var line := "An upset at %s. %s beat %s, %d–%d. Playing %s took %s. That capture earned %d of the winner’s Cassino points." % [game.venue().name,who,opponent.name,player.points,opponent.points,capture.card,capture.taken,capture.points]
	home.upset_wire = {"night":home.night,"line":line,"opponent":opponent.name,"venue":game.venue().id,"play":capture.duplicate(),"scores":[player.points,opponent.points]}
