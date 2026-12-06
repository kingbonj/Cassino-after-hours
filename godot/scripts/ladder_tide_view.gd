extends RefCounted

const Ladder = preload("res://scripts/ladder.gd")
const Tide = Ladder.TideRoute
const HUD = preload("res://scripts/brass_hud.gd")
const Dialogue = preload("res://scripts/dialogue_actions.gd")
const Journey = preload("res://scripts/journeys.gd")
const STREET = preload("res://assets/art/boiler_walk.png")
const LANDING = preload("res://assets/art/apartment_landing.png")
const SITE_ART = preload("res://assets/art/tide_clock.png")
const MORNING = preload("res://assets/art/tide_daybreak_quay.png")
const EGG = preload("res://assets/art/ladder_tide/assembled_egg.png")
const Story = Ladder.Story
const StoryView = preload("res://scripts/ladder_story_view.gd")
const Finale = preload("res://scripts/ladder_story_finale.gd")

static func interrupt(home, back: Callable) -> bool:
	if not Ladder.can_prepare(home.game): return false
	if Tide.intro_due(home.game):
		introduce(home,back)
		return true
	var proposal := Tide.offer(home.game)
	if proposal.is_empty(): return false
	trade(home,proposal,back)
	return true

static func introduce(home, back: Callable, error := "") -> void:
	var next := func():
		if Tide.introduce(home.game) != OK:
			introduce(home,back,"Couldn’t file the conversation. Try again.")
		elif not interrupt(home,back): back.call()
	if Story.active(home.game) and error.is_empty():
		StoryView.scene(home,Story.lines("boiler/stranger"),STREET,next,{},"",0,"ladder_stranger")
		return
	scene(home,Tide.DATA.data.introduction,false,STREET)
	if not error.is_empty(): home.front.words(error,Rect2(391,415,498,33),16,HUD.BRASS)
	home.front.ui.set_meta("menu_back",next)
	Dialogue.install_skip(home.front.ui.get_node("DialogueBox"),next)
	Dialogue.text_button(home.front,"CONTINUE",Rect2(645,477,248,38),next,HUD.ActionStyle.PLAY,true).grab_focus()

static func scene(home, copy: String, requires_answer := false, location: Texture2D = LANDING) -> void:
	home.conversation("ladder_stranger",Tide.STRANGER,Tide.STRANGER,location,requires_answer)
	home.text_page([copy],Rect2(390,145,506,224),19,HUD.PAPER)

static func encore(home, resume: Callable, error := "") -> void:
	if Story.active(home.game) and error.is_empty():
		var next := func():
			var record := Tide.book(home.game)
			if record.get("encore","") != "refused" and Tide.advance_encore(home.game,"refused") != OK:
				encore(home,resume,"Couldn’t save the conversation. Try again.")
			elif Tide.advance_encore(home.game,"seen") != OK:
				encore(home,resume,"Couldn’t save the conversation. Try again.")
			else: resume.call()
		StoryView.scene(home,Story.lines("tide/encore"),LANDING,next,{},"",0,"ladder_stranger")
		return
	var refused: bool = Tide.book(home.game).get("encore","") == "refused"
	scene(home,Tide.DATA.data.encore_refusal if refused else Tide.DATA.data.encore_offer,true)
	var front = home.front
	front.ui.set_meta("menu_back",home.room)
	Dialogue.text_button(front,"APARTMENT",Rect2(390,479,191,38),home.room)
	var advance := func():
		if Tide.advance_encore(home.game,"seen" if refused else "refused") != OK:
			encore(home,resume,"Couldn’t save the conversation. Try again.")
		elif refused: resume.call()
		else: encore(home,resume)
	if not error.is_empty(): front.words(error,Rect2(390,424,505,36),16,HUD.BRASS)
	Dialogue.text_button(front,"CONTINUE TO VENUE" if refused else "I’M KEEPING IT",Rect2(606,479,286,38),advance,HUD.ActionStyle.PLAY,true).grab_focus()

static func trade(home, proposal: Dictionary, back: Callable, confirming := false, error := "", heard := false) -> void:
	var game = home.game
	var front = home.front
	if Story.active(game) and not confirming and not heard and proposal.id == "egg/copper_hinge":
		var next := trade.bind(home,proposal,back,false,error,true)
		StoryView.scene(home,Story.lines("lock-in/hinge_offer"),LANDING,next,{},"",0,"ladder_stranger")
		return
	var item: Dictionary = game.loot.item(proposal.id)
	var reward: Dictionary = game.loot.item(proposal.prize)
	var prompt: String = "Hand over the %s for %d credits and %s? This piece cannot be recovered in this career." % [
		item.name.to_lower(),proposal.credits,reward.name.to_lower()] if confirming else proposal.line
	if confirming and Story.active(game):
		prompt += "\n\nSelling any fragment closes the hidden ending for this career."
	scene(home,prompt,true)
	var picture: TextureRect = front.picture(Collectibles.icon(front.art,item),Rect2(389,358,78,78))
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	Collectibles.hover(picture,Collectibles.tooltip(item,"",true))
	front.words(item.name,Rect2(480,361,413,28),17,Collectibles.COLOURS[item.tier])
	front.words("%d credits and %s" % [proposal.credits,reward.name],Rect2(480,391,413,25),17,HUD.BRASS)
	front.words(Collectibles.effect_text(reward),Rect2(480,417,413,25),15,HUD.PAPER)
	if not error.is_empty(): front.words(error,Rect2(389,444,504,29),15,HUD.BRASS)
	var keep := answer.bind(home,proposal,back,false)
	var cancel := trade.bind(home,proposal,back,false,"",true) if confirming else keep
	front.ui.set_meta("menu_back",cancel)
	Dialogue.text_button(front,"BACK TO THE OFFER" if confirming else "KEEP THE PIECE",Rect2(389,478,238,38),cancel).grab_focus()
	var sell := answer.bind(home,proposal,back,true) if confirming else trade.bind(home,proposal,back,true)
	Dialogue.text_button(front,"SELL PERMANENTLY" if confirming else "CONSIDER THE OFFER",Rect2(649,478,244,38),sell,HUD.ActionStyle.STANDARD,true)

static func answer(home, proposal: Dictionary, back: Callable, sell: bool) -> void:
	if Tide.answer(home.game,proposal.id,sell) != OK:
		trade(home,proposal,back,sell,"Couldn’t save the decision. Try again.",true)
		return
	if Story.active(home.game):
		var next := func():
			if not interrupt(home,back): back.call()
		StoryView.scene(home,Story.lines("stranger/sold" if sell else "stranger/refused"),LANDING,next,{},"",0,"ladder_stranger")
		return
	if sell:
		scene(home,Tide.DATA.data.sale_reply)
		home.front.ui.set_meta("menu_back",back)
		Dialogue.text_button(home.front,"CONTINUE",Rect2(645,477,248,38),back,HUD.ActionStyle.PLAY,true).grab_focus()
	elif not interrupt(home,back): back.call()

static func travel(home) -> void:
	if not Tide.can_visit(home.game):
		home.room()
		return
	var route := {"site":Tide.SITE.id,"key":Tide.SITE.id,"name":Tide.SITE.name,
		"transport":Journey.TRANSPORT[Tide.SITE.id],"interior":SITE_ART.resource_path,
		"music":"observatory_march","passage":[],"fate":""}
	if Story.active(home.game): route.music = ""
	home.walk(true,observatory.bind(home),route)

static func observatory(home, error := "") -> void:
	var game = home.game
	var front = home.front
	if not Tide.can_visit(game):
		home.room()
		return
	if Tide.book(game).has("ending"):
		ending(home)
		return
	if Story.active(game) and not Story.book(game).get("tide_arrived",false) and error.is_empty():
		front.soundtrack.stop()
		var next := func():
			Story.book(game).tide_arrived = true
			if game.save() != OK:
				Story.book(game).erase("tide_arrived")
				observatory(home,"Couldn’t save your arrival. Try again.")
			else: observatory(home)
		var rows := [["",Tide.DATA.data.arrival]] + Story.lines("tide/notes") + Story.lines("tide/len") + Story.lines("tide/watch") + Story.lines("tide/approach")
		StoryView.scene(home,rows,SITE_ART,next,{},"tide/arrival",0,"ladder_tide")
		return
	home.canvas("home_ladder_tide",SITE_ART)
	front.ui.set_meta("menu_back",home.room)
	HUD.plate(front.ui,Rect2(77,139,294,339),HUD.WALNUT,HUD.BRONZE,2)
	var egg: TextureRect = front.picture(EGG,Rect2(95,154,258,261))
	egg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	front.words("MYTHIC · THE ASSEMBLED EGG",Rect2(91,422,266,34),15,Collectibles.COLOURS[Collectibles.MYTHIC],true)
	HUD.plate(front.ui,Rect2(459,90,439,421),HUD.WALNUT,HUD.BRASS,2)
	front.words(Tide.SITE.name,Rect2(480,107,393,46),26,HUD.BRASS).name = "FolioTitle"
	var copy := "Take the seat Len set for you." if Story.active(game) else str(Tide.DATA.data.arrival)
	home.text_page([copy],Rect2(480,164,393,183),18,HUD.PAPER)
	front.words("Royal Cassino · Win by two points",Rect2(480,352,393,44),17,HUD.BRASS)
	if not error.is_empty(): front.words(error,Rect2(480,404,393,32),15,HUD.PAPER)
	front.action("APARTMENT",Rect2(480,449,170,39),home.room)
	front.action("TAKE YOUR SEAT",Rect2(664,449,209,39),seat.bind(home),true).grab_focus()

static func seat(home) -> void:
	if Ladder.enter_tide(home.game) != OK:
		observatory(home,"Couldn’t take the seat. Try again.")
		return
	if Story.active(home.game) and not Story.book(home.game).get("tide_spoken",false):
		Story.book(home.game).tide_spoken = true
		StoryView.scene(home,Story.lines("tide/before"),SITE_ART,home.front.launch.bind(home.game),{},"",0,"ladder_tide")
	else: home.front.launch.call_deferred(home.game)

static func ending(home) -> void:
	var front = home.front
	if not Tide.book(home.game).has("ending"):
		home.room()
		return
	if Story.active(home.game):
		var answer: String = Tide.book(home.game).get("resolution","")
		if answer != "": Finale.hidden(home,answer,Finale.complete_hidden.bind(home))
		else: StoryView.scene(home,Story.lines("tide/won"),SITE_ART,resolve.bind(home),{},"",0,"ladder_tide_ending")
		return
	home.canvas("home_ladder_tide_ending",MORNING)
	front.ui.set_meta("menu_back",home.room)
	HUD.plate(front.ui,Rect2(429,83,483,439),HUD.WALNUT,HUD.BRASS,2)
	front.words(Tide.DATA.data.ending_title,Rect2(450,102,439,48),29,HUD.BRASS).name = "FolioTitle"
	home.text_page([Tide.DATA.data.ending],Rect2(450,159,439,277),18,HUD.PAPER)
	front.action("RETURN TO THE APARTMENT",Rect2(580,460,310,39),home.room,true).grab_focus()

static func resolve(home, error := "") -> void:
	var options := []
	for row in [
		["BRING LEN HOME","rescue","Try to bring Len through and close the connection."],
		["DESTROY THE EGG","destroy","Break the instrument. Len stays behind."],
		["KEEP THE EGG","keep","Take the instrument and leave Len where he is."]
	]:
		var choose := func():
			if Tide.resolve(home.game,row[1]) == OK: ending(home)
			else: resolve(home,"Couldn’t save your decision. Try again.")
		options.append([row[0],choose,row[2]])
	StoryView.choices(home,"Len","THE INSTRUMENT","Len is beside the table. The egg is within reach.",SITE_ART,options,error,"ladder_tide_ending")
