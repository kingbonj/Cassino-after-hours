extends RefCounted

const Ladder = preload("res://scripts/ladder.gd")
const Story = Ladder.Story
const View = preload("res://scripts/ladder_story_view.gd")
const TIDE_ART = preload("res://assets/art/tide_daybreak_quay.png")

static func backdrop(game, site: String) -> Texture2D:
	var v := Ladder.venue_named(game,site)
	return load("res://assets/generated/venue_%s.png" % v.id)

static func championship(home, message := "") -> void:
	var game = home.game
	var story := Story.book(game)
	var phase: String = story.get("finale","celebrate")
	var host := "The Host"
	var setting := backdrop(game, "cellar" if phase in ["return","truth","consequences","next_year"] else "host")
	var next := func(target: String, fields := {}): advance(home,phase,target,fields)
	if not message.is_empty():
		View.choices(home,host,host,message,setting,[["TRY AGAIN",championship.bind(home)]], "","ladder_closing")
		return
	match phase:
		"celebrate": show(home,Story.lines("host/won_title"),setting,next.bind("account"))
		"account": show(home,Story.lines("final/account"),setting,next.bind("disclose"))
		"disclose":
			var options := []
			for choice in [
				["GIVE IT TO NELL","nell","Nell decides how to use the statement."],
				["GIVE IT TO THE GAZETTE","gazette","The Gazette publishes the cover-up."],
				["GIVE IT TO THE AUTHORITIES","authorities","The police reopen the case."],
				["SETTLE PRIVATELY","private","Nell hears the truth in private. The statement stays out of the paper."]
			]:
				options.append([choice[0],next.bind("answer",{"disclosure":choice[1]}),choice[2]])
			View.choices(home,host,"THE HOST’S ACCOUNT","Nell will hear what happened to Len’s wages and why the police were misled.",setting,options,"","ladder_closing")
		"answer": show(home,Story.lines("final/disclosure_"+story.disclosure),setting,next.bind("nomination_prompt"))
		"nomination_prompt": show(home,Story.lines("final/nominate_prompt"),setting,next.bind("nominate"))
		"nominate":
			var options := []
			for sheet: Dictionary in Ladder.sheets():
				if sheet.venue == "host": continue
				var venue := Ladder.venue_named(game,sheet.venue)
				options.append([str(venue.name).to_upper(),next.bind("nomination_reply",{"nominee":sheet.venue,"nominee_name":venue.name})])
			View.choices(home,"","THE OPEN QUALIFIER","Choose the room that will host next season’s open qualifier.",setting,options,"","ladder_closing")
		"nomination_reply":
			var path := "cellar" if story.nominee == "cellar" else "other"
			show(home,Story.lines("final/nominate_"+path),setting,next.bind("ninth" if Ladder.TideRoute.can_visit(game) else "return"))
		"ninth":
			show(home,Story.lines("tide/ninth"),setting,next.bind("assemble"))
		"assemble":
			show(home,Story.lines("tide/assemble"),backdrop(game,"penthouse"),next.bind("tide_offer"))
		"tide_offer":
			View.choices(home,host,"THE ASSEMBLED EGG","Its pointer gives the bearing to the Tide Observatory.",setting,[
				["FOLLOW THE BEARING",next.bind("defer",{"tide_departure":true})],
				["TAKE THE CUP HOME",next.bind("return")]],"","ladder_closing")
		"defer":
			close(home,true)
		"return": show(home,Story.lines("final/return"),setting,next.bind("truth"))
		"truth": show(home,Story.lines("final/truth"),setting,next.bind("consequences"))
		"consequences": show(home,Story.lines("final/disclosed_"+story.disclosure),setting,next.bind("next_year"))
		"next_year":
			var path := "cellar" if story.nominee == "cellar" else "other"
			var rows := Story.lines("final/next_year_"+path).duplicate()
			if path == "other": rows.push_front(["Mae Orr","{nominee} will host next season's open qualifier."])
			show(home,rows,backdrop(game,story.nominee),next.bind("done"),"RETURN TO THE APARTMENT")
		"done": close(home,false)

static func show(home, rows: Array, texture: Texture2D, callback: Callable, caption := "CONTINUE") -> void:
	View.scene(home,rows,texture,callback,{},"",0,"ladder_closing",caption)

static func advance(home, expected: String, next: String, fields := {}) -> void:
	var game = home.game
	var run := Ladder.book(game)
	var previous: Dictionary = run.letters.duplicate(true)
	if fields.has("disclosure"):
		run.letters.len_account = {"subject":"The Host’s signed account · Leonard","text":account(fields.disclosure)}
	if fields.has("nominee"):
		run.letters.open_qualifier = {"subject":"The open qualifier","text":"The champion has nominated %s to hold next season's open qualifier." % fields.nominee_name}
	if Story.advance(game,expected,next,fields) != OK:
		run.letters = previous
		championship(home,"Couldn't save this decision. Try again.")
	else: championship(home)

static func account(disclosure: String) -> String:
	match disclosure:
		"nell": return "Nell has the original statement and will decide who may read it."
		"gazette": return "The Host confirmed that Leonard attended the gathering at the Tide Observatory. He paid the porter to give a false account and ordered a clerk to collect Leonard's wages."
		"authorities": return "The police have received the Host’s signed statement. They have asked Nell to attend the station as the case is reopened."
		_: return "Nell knows how the Host arranged the collection of Leonard’s wages and the porter’s false statement. The account remains private."

static func close(home, defer := false) -> void:
	var game = home.game
	var run := Ladder.book(game)
	var story := Story.book(game)
	var previous: String = story.finale
	run.erase("closing_pending")
	story.finale = "deferred" if defer else "closed"
	if game.save() != OK:
		run.closing_pending = true
		story.finale = previous
		championship(home,"Couldn't save the ending. Try again.")
		return
	home.room()

static func hidden(home, ending: String, continuation: Callable) -> void:
	var next := continuation
	var quay := backdrop(home.game,"cellar")
	match ending:
		"rescue": next = View.scene.bind(home,Story.lines("tide/home")+Story.lines("tide/reunion"),quay,continuation,{},"",0,"ladder_tide_ending")
		"destroy": next = View.scene.bind(home,Story.lines("tide/alone"),quay,continuation,{},"",0,"ladder_tide_ending")
	View.scene(home,Story.lines("tide/"+ending),TIDE_ART,next,{},"",0,"ladder_tide_ending")

static func return_to_nell(home) -> void:
	var game = home.game
	var run := Ladder.book(game)
	run.closing_pending = true
	if Story.advance(game,"deferred","return") == OK: championship(home)
	else:
		run.erase("closing_pending")
		home.room()

static func complete_hidden(home) -> void:
	var game = home.game
	var record := Ladder.TideRoute.book(game)
	var story := Story.book(game)
	if record.get("ending_seen",false):
		home.room()
		return
	var previous := story.duplicate(true)
	var run := Ladder.book(game)
	record.ending_seen = true
	if story.get("finale") == "deferred":
		run.closing_pending = true
		story.finale = "return"
	if game.save() != OK:
		record.erase("ending_seen")
		game.profile.ladder.open_seat = previous
		if previous.finale == "deferred": run.erase("closing_pending")
		View.choices(home,"","THE MORNING COUNT","Couldn't save the ending.",TIDE_ART,[["TRY AGAIN",complete_hidden.bind(home)]])
		return
	home.room()
