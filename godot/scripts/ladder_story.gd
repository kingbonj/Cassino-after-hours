extends RefCounted
## The authored story belongs to a career, independently of the Cassino deal.

const DATA = preload("res://data/open_seat.json")
const RETRIES := {
	"Beatrice Pike":"Ready to have another go?",
	"Kit":"Thought you might be back.",
	"Therese Voerman":"Very well. Another match.",
	"Jeanette Voerman":"Missed me already?",
	"The Host":"By all means. Let's play again."
}

static func active(game) -> bool:
	return game.profile.get("ladder",{}).has("open_seat")

static func book(game) -> Dictionary:
	return game.profile.ladder.open_seat

static func lines(key: String) -> Array:
	return DATA.data.scenes.get(key,[])

static func stage(fixture: Dictionary) -> String:
	return "title" if fixture.kind == "boss" else str(int(fixture.number))

static func intro_key(fixture: Dictionary) -> String:
	return str(fixture.id) + "/" + str(fixture.get("host",""))

static func before(game, site: String, fixture: Dictionary) -> Array:
	var fighter: String = fixture.opponents[0]
	var heard: Dictionary = book(game).get_or_add("before",{})
	if heard.has(intro_key(fixture)):
		return [[fighter,RETRIES.get(fighter,"Another game? All right, then.")]]
	if site == "asylum":
		var route := "asylum/" + str(fixture.host)
		return lines(route+"_arrival") + lines(route+"_before")
	var scene := lines(site+"/before_"+stage(fixture))
	return scene.duplicate() if not scene.is_empty() else [[fighter,fixture.get("intro_line","")]]

static func heard_intro(game, fixture: Dictionary) -> void:
	if active(game) and fixture.has("story_intro"):
		book(game).get_or_add("before",{})[intro_key(fixture)] = true

static func record_win(game, site: String, fixture: Dictionary, result: Dictionary) -> void:
	if not active(game) or fixture.kind not in ["heat","boss"]: return
	var queue: Array = book(game).get_or_add("queue",[])
	var context := {"scoreline":"%d points." % (int(result.best)-int(result.get("runner",0)))}
	if site == "cellar" and fixture.kind == "heat" and int(fixture.number) == 1:
		var other: int = game.state.standings.filter(func(row): return int(row.seat) != 0)[0].points
		context.scoreline = "%d point%s." % [int(result.best)-other,"" if int(result.best)-other == 1 else "s"]
	if site == "asylum":
		queue.append({"id":"asylum/"+str(fixture.host)+"_won","site":site,"context":{}})
	elif site == "host" and fixture.kind == "boss":
		book(game).finale = "celebrate"
	else:
		var id := site+"/won_"+stage(fixture)
		var after := {"id":id,"site":site,"context":context}
		if lines(id).is_empty():
			after.rows = [[fixture.opponents[0],fixture.get("won_line","")]]
		queue.append(after)
		if fixture.kind == "heat" and int(fixture.number) == 1 and not lines(site+"/between").is_empty():
			queue.append({"id":site+"/between","site":site,"context":context})
		elif fixture.kind == "boss" and not lines(site+"/departure").is_empty():
			queue.append({"id":site+"/departure","site":site,"context":context})
		if site == "carriage" and fixture.kind == "boss" and game.Asylum.turned(game):
			queue.append({"id":"carriage/vampire","site":site,"context":{}})
		if site == "speakeasy" and fixture.kind == "boss":
			game.profile.ladder.letters.open_seat_nell = DATA.data.letters.lantern.duplicate()
		if site in ["carriage","salon"] and fixture.kind == "boss":
			var name := "Enid" if site == "carriage" else "June"
			var note := "Enid has written to me about the porter. I read it twice before I showed Kit. Thank you for asking her." if site == "carriage" else "June wrote to me about the dinner. I haven't answered yet. I think I shall."
			game.profile.ladder.letters["open_seat_"+site] = {"subject":"Nell · "+name+"'s letter","text":note}

static func pending(game) -> Dictionary:
	if not active(game): return {}
	var queue: Array = book(game).get("queue",[])
	return {} if queue.is_empty() else queue.front()

static func finish(game, id: String, response := "") -> Error:
	if pending(game).get("id") != id: return ERR_UNAVAILABLE
	var story := book(game)
	var queue: Array = story.queue
	var entry: Dictionary = queue.pop_front()
	var previous: String = story.get("asylum_response","")
	if not response.is_empty(): story.asylum_response = response
	var error: Error = game.save()
	if error != OK:
		queue.push_front(entry)
		if previous.is_empty(): story.erase("asylum_response")
		else: story.asylum_response = previous
	return error

static func context(game, additions := {}) -> Dictionary:
	var fragment := ""
	var source := ""
	var owned: Dictionary = Collectibles.account(game.profile).owned
	for entry: Dictionary in game.Ladder.TideRoute.pieces():
		if not owned.has(entry.id): continue
		fragment = entry.id
		source = "It was included among the championship prizes."
		match entry.source:
			"pier": source = "I caught it at Sunset Pier."
			"box": source = "It came out of a lockbox."
		break
	var titles: int = game.profile.ladder.titles.size()
	var value := {
		"player":game.persona_name(),"titles":titles,
		"nominee":book(game).get("nominee_name",""),
		"instrument_question":"Where did you acquire this?" if fragment != "" else "This is a tracing I made of one of the pieces.",
		"fragment_source":source if fragment != "" else "I haven't got a piece to show you.",
		"instrument_tracing":"I've seen another piece with similar engravings." if fragment != "" else "This is enough to show you what caught my eye.",
		"trade_offer":"{amount} credits, and a surveyor's gauge.".format({"amount":book(game).get("last_offer",0)}) if book(game).has("last_offer") else "He wanted to buy whichever pieces I found."
	}
	value.merge(additions,true)
	return value

static func advance(game, expected: String, next: String, fields := {}) -> Error:
	var story := book(game)
	if story.get("finale","") != expected: return ERR_UNAVAILABLE
	var previous := story.duplicate(true)
	story.finale = next
	story.merge(fields,true)
	var error: Error = game.save()
	if error != OK: game.profile.ladder.open_seat = previous
	return error
