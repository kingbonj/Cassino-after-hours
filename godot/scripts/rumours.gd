extends RefCounted

const Emphasis = preload("res://scripts/dialogue_emphasis.gd")
const Social = preload("res://scripts/social_bonds.gd")
const CAPTION := "ASK ABOUT RUMOURS"
const TOOLTIP := "Ask what’s being said around the harbour."
const PLACES := Color("#8edbc8")
const ITEMS := Color("#ffcf83")
const LOCAL_NAMES := {
	"Edwin Glass":"Edwin Glass", "Vera":"Vera Lark", "May Salter":"May Salter",
	"Juno":"Juno Maddox", "Julian Bellis":"Julian Bellis", "Mae Orr":"Mae Orr",
	"Silas Wick":"Silas Wick", "Voermans":"Therese Voerman",
	"H. P. Lovecraft":"H. P. Lovecraft", "Nikola Tesla":"Nikola Tesla",
}
static var voices: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rumours.json"))
static var terms := RegEx.create_from_string("\\{([npi]):([^{}]+)\\}")

# Addresses shared outside their local bar or offered by a named patron.
const PATRON_LEADS := {
	"Nell":["asylum","The bus used to turn under the brass canopy at {p:The Asylum}. Drop in for the dance floor. If you want to play, ask the owner in her booth about the gallery."],
	"Hettie Pike":["asylum","The laundry girls taught me the steps at {p:The Asylum}. Follow the brass canopy."],
	"Dev Malik":["asylum","Get off the tram when you see the brass canopy at {p:The Asylum}. The band starts before my last round."],
	"Osric Bell":["hotel","The packet crews stay at {p:The Packet House}. {n:Vera Lark} keeps their duplicate slips under her counter."],
	"Agnes Roe":["ward","Take the fitter’s steps to {p:Ward Seven}. {n:Juno Maddox} runs a Cassino table there on visiting nights."],
	"Marnie Flint":["whaling","{n:May Salter} keeps the remaining gear at the {p:Old Whaling Station}. Go past the last oil shed."],
	"Bea Finch":["wire","I carry the late figures to {p:Circuit Wire Studio}. {n:Mae Orr} reads them on the wireless."],
	"Edwin Glass":["reading","I keep the scorebooks at the {p:Mariners’ Reading Room}. Ask me for the one with the clock drawn in the margin."],
	"Silas Wick":["light","Come down to {p:Widow’s Light} when the tender runs. I’ll show you the old watch book."],
	"Julian Bellis":["cinema","I still show the old match reels at {p:Bellis’s Picture House}. The splice jumps just as the winner stands up."],
	"Suri Bellweather":["press","The printer sent me for a missing column. I found it on the stairs at {p:Lovecraft’s Press Lodgings}, under {n:H. P. Lovecraft}’s tea tray. Knock while the press is still running."],
	"Nikola Tesla":["tesla","If you’d like to hear the pump at work, try {p:Tesla’s Generating Room} on a visiting day. Bring a good ear."],
	"H. P. Lovecraft":["press","There is a spare chair at {p:Lovecraft’s Press Lodgings} if you come before the printer sends upstairs for copy."],
}

const LATER_TALK := {
	"Nell":[4,"I’ve seen people spend the {i:Midnight route punch} at the wrong counter. It came from the last bus, before the new tickets."],
	"Mara":[4,"When the league first paid for a supper, they gave us the purse in copper. {n:Beatrice Pike} weighed it on the flour scales."],
	"Ellis":[5,"The {p:Paper Lantern} used to pin an inventory beside the coats. Nowadays the coat checks are the only papers anyone leaves there."],
	"June":[8,"Someone offered to buy the {i:Enamel shell} if we took it out of the piano. I told them they’d have to buy the piano too."],
	"Celeste":[9,"The people with the best view at the {p:Penthouse} can’t always hear the score. {n:Sylvia Crane} tells them on the way down."],
	"Dorian Quill":[10,"The {p:Counting Room} used to seal its latest count in wax. The clerks stopped after someone pressed their tram ticket into the seal."],
	"The Host":[11,"People ask whether I keep the winning slips. Most of the letters I receive are about hands that lost."],
}

# Portraits use personal names while older conversation and save records use
# the original role names. Both address the same speaker and nightly limit.
static func speaker_key(actor: String) -> String:
	return actor if voices.has(actor) else Social.actor_key(actor)

static func eligible(game, actor: String) -> bool:
	actor = speaker_key(actor)
	if not voices.has(actor) or game.Social.refuses(game,actor) or game.state.is_empty() or game.is_classic() or game.state.get("practice",false):
		return false
	var person: Dictionary = game.circuit_file().people.get(actor,{})
	return person.get("status","alive") == "alive" and (game.persona_id().is_empty() or speaker_key(game.persona_name()) != actor)

static func available(game, actor: String) -> bool:
	actor = speaker_key(actor)
	if not eligible(game,actor): return false
	var asked: Dictionary = game.apartment().get("rumours_asked_night",{})
	var display: String = Emphasis.Speech.display_name(actor)
	var night: int = game.apartment().night
	return asked.get(actor,-1) != night and asked.get(display,-1) != night

static func has_unheard(game, actor: String) -> bool:
	actor = speaker_key(actor)
	if not available(game,actor) or game.TableReactions.relationship(game,actor,false) == "distant": return false
	var common: Dictionary = game.apartment().get("rumours_heard",{}).get(actor,{})
	var knowledge: Dictionary = game.Ninth.record(game).get("knowledge_rumours_heard",{}).get(actor,{}) if game.Ninth.active(game) else {}
	for row: Dictionary in candidates(game,actor):
		var heard := knowledge if row.has("knowledge") else common
		if not heard.has(row.id): return true
	return false

static func decorate(option: Button,game,actor: String) -> void:
	option.tooltip_text = TOOLTIP
	if not has_unheard(game,actor):
		preload("res://scripts/dialogue_topics.gd").muted(option,"Nothing new to share at present. You can still ask.")

static func address_name(game, id: String) -> String:
	return "The Asylum" if id == "asylum" else game.Town.sites[id].name

static func known(game, id: String) -> bool:
	return game.Asylum.discovered(game) if id == "asylum" else game.Town.discovered(game,id)

static func candidates(game, actor: String) -> Array:
	actor = speaker_key(actor)
	var rows := []
	for site: String in game.staff.LOCAL_LEADS:
		if game.staff.roster[site].bar != actor: continue
		for id: String in game.staff.LOCAL_LEADS[site]:
			var line: String = game.staff.LOCAL_LEADS[site][id][1]
			rows.append({"id":"address/"+id,"address":id,"line":line})
	if PATRON_LEADS.has(actor):
		var row: Array = PATRON_LEADS[actor]
		rows.append({"id":"address/"+row[0],"address":row[0],"line":row[1]})
	if game.Ninth.active(game):
		var knowledge = game.Ninth.Knowledge
		if actor == "Otto Pines" and game.Ninth.raid_known(game):
			if knowledge.learned(game,"lantern/tags",actor) or knowledge.learned(game,"lantern/tags","Lionel Ash"):
				rows.append({"id":"raid_correction","line":"There was a launch tag in the bag, apparently. The band’s asking when they can go back to work. I told them they’re welcome to rehearse here.","knowledge":"lantern/tags"})
			else:
				rows.append({"id":"raid_till","line":"Two of our regulars left the {p:Paper Lantern} before the police got there. They reckon it was the till. You were in that room, weren’t you?","knowledge":"lantern/till"})
		if actor == "Bea Finch" and game.Ninth.record(game).get("public_titles",{}).size() >= 5:
			rows.append({"id":"palace_rumour","line":"A man at the sports desk claims every spade counts a point at the {p:Glass Palace}. He has two tickets to sell, and I notice he doesn’t say whose rules he read.","knowledge":"rumour/palace_spades"})
	if LATER_TALK.has(actor) and game.tailor_progress() >= LATER_TALK[actor][0]:
		rows.append({"id":"later","line":LATER_TALK[actor][1]})
	var raid_known: bool = game.Ninth.raid_known(game) if game.Ninth.active(game) else game.apartment().has("lantern_raid_night")
	if raid_known and actor in ["Pearl Finch","Sylvie Day"]:
		var line := "I keep getting asked when the {p:Paper Lantern} game will resume. Nobody who was actually there has asked me what was in the till." if actor == "Pearl Finch" else "The regulars keep saying they came for the money. I was there. They wanted a piece of paper."
		if game.Ninth.active(game):
			line = game.Ninth.lantern_staff_account(game,actor,true)
		var active_lead: bool = actor == "Sylvie Day" and (not game.Ninth.active(game) or not game.Ninth.record(game).choices.has("speakeasy"))
		rows.append({"id":"lantern_raid","line":line,"lead":"lantern_raid"} if active_lead else {"id":"lantern_raid","line":line})
	for index in voices[actor].talk.size():
		rows.append({"id":"talk/"+str(index),"line":voices[actor].talk[index]})
	return rows

static func lead_key(row: Dictionary) -> String:
	return row.get("address",row.get("lead",""))

static func leads(game) -> Dictionary:
	var entries := {}
	var heard: Dictionary = game.apartment().get("rumours_heard",{})
	for actor: String in heard:
		if not voices.has(actor): continue
		for row: Dictionary in candidates(game,actor):
			var key := lead_key(row)
			if key.is_empty() or not heard[actor].has(row.id): continue
			var entry: Dictionary = entries.get_or_add(key,{"speaker":actor,"reply":row,"sources":[]})
			entry.sources.append(actor)
	return entries

static func unasked_address(game, actor: String) -> bool:
	actor = speaker_key(actor)
	if not available(game,actor) or game.TableReactions.relationship(game,actor,false) == "distant": return false
	var heard: Dictionary = game.apartment().get("rumours_heard",{}).get(actor,{})
	for row: Dictionary in candidates(game,actor):
		var address: String = row.get("address","")
		if not address.is_empty() and not heard.has(row.id) and not known(game,address): return true
	return false

static func local_contacts(game) -> Array:
	var contacts := []
	if not game.story_available(): return contacts
	for level in range(1,game.LEVELS+1):
		if game.ticket(level).is_empty(): continue
		var venue: Dictionary = game.venue_at(level)
		if not game.staff.LOCAL_LEADS.has(venue.id): continue
		var actor: String = game.staff.roster[venue.id].bar
		if unasked_address(game,actor):
			contacts.append({"actor":actor,"venue":venue.name,"site":venue.id})
	return contacts

static func destination_path(address: String) -> String:
	return "World Map"

static func contact_name(game, address: String) -> String:
	if address != "asylum": return game.Town.host(game,address)
	var shift: String = game.Asylum.on_duty(game)
	return game.guests.cast[shift].name if not shift.is_empty() else "Voermans"

static func next_contact(game, address: String) -> String:
	if address == "asylum":
		if game.Asylum.barred(game): return "The porter has barred entry."
		if game.Asylum.invited(game): return "Show your invitation at the Private Gallery when a proprietor is in. " + game.Asylum.SHIFT_HOURS
		if not game.Asylum.owner_present(game): return game.Asylum.owner_absence(game)
		return "Speak to %s in her booth tonight. Choose Sit with her a little longer to get to know her and earn a Private Gallery invitation." % contact_name(game,address)
	var host: String = game.Town.host(game,address)
	if not game.patron_available(host): return game.Town.host_absence(game,address)
	if game.Social.refuses(game,host): return "%s is unwilling to see you." % host
	var next := "Choose Speak to %s. Open %s." % [contact_name(game,address),game.Town.hours(address)]
	if game.Town.open(game,address) and not game.Town.host_present(game,address):
		next += "\n" + game.Town.host_absence(game,address)
	return next

static func ask(game, actor: String, requested_address := "") -> Dictionary:
	actor = speaker_key(actor)
	if not available(game,actor): return {}
	var before: Dictionary = game.profile.duplicate(true)
	var home: Dictionary = game.apartment()
	home.get_or_add("rumours_asked_night",{})[actor] = home.night
	if game.TableReactions.relationship(game,actor,false) != "distant":
		var heard: Dictionary = home.get_or_add("rumours_heard",{}).get_or_add(actor,{})
		for row: Dictionary in candidates(game,actor):
			var address: String = row.get("address","")
			if requested_address != "" and address != requested_address: continue
			var record := heard
			if row.has("knowledge"):
				record = game.Ninth.record(game).get_or_add("knowledge_rumours_heard",{}).get_or_add(actor,{})
			if record.has(row.id): continue
			var new_address := not address.is_empty() and not known(game,address)
			record[row.id] = true
			if row.has("knowledge"):
				game.Ninth.Knowledge.receive(game,row.knowledge,actor,"bar rumour","player","uncertain")
			var saved: bool
			if new_address and address == "asylum":
				saved = game.Asylum.write(game,{"address":true})
			elif new_address:
				saved = game.Town.write(game,address,{"address":true})
			else:
				saved = game.save() == OK
			if saved:
				return {"line":row.line,"address":address,"new":new_address,"filed":not lead_key(row).is_empty(),"knowledge":row.get("knowledge","")}
			game.profile = before
			game.capture_snapshot()
			return {"line":"The rumour couldn’t be saved. You can ask again."}
	if game.save() == OK:
		return {"line":voices[actor].quiet}
	game.profile = before
	game.capture_snapshot()
	return {"line":"The rumour couldn’t be saved. You can ask again."}

static func display(game, reply: Dictionary) -> Dictionary:
	var prose: String = reply.get("line","")
	var marks := {}
	for token in terms.search_all(prose):
		var phrase := token.get_string(2)
		prose = prose.replace(token.get_string(),phrase)
		var kind := token.get_string(1)
		marks[phrase] = Emphasis.Speech.colour(phrase,game) if kind == "n" else PLACES if kind == "p" else ITEMS
	var address: String = reply.get("address","")
	if not address.is_empty():
		var name := address_name(game,address)
		var aliases := {"ward":["Harbour Infirmary","Ward Seven"], "cinema":["picture house"]}
		for phrase: String in [name,name.trim_prefix("The ")] + aliases.get(address,[]):
			var start := prose.findn(phrase)
			if start >= 0: marks[prose.substr(start,phrase.length())] = PLACES
		for phrase: String in LOCAL_NAMES:
			if prose.contains(phrase) and not marks.has(phrase):
				marks[phrase] = Emphasis.Speech.colour(LOCAL_NAMES[phrase],game)
	return {"text":prose,"marks":marks}

static func show_reply(rows: Control, game, reply: Dictionary, ink: Color) -> void:
	var copy := display(game,reply)
	Emphasis.paragraph(rows,copy.text,ink,copy.marks,19)
	if reply.get("new",false):
		var location := address_name(game,reply.address)
		var folder := destination_path(reply.address)
		Emphasis.paragraph(rows,"New address on %s · %s" % [folder,location],ink,{location:PLACES},16)
		var actor := contact_name(game,reply.address)
		Emphasis.paragraph(rows,next_contact(game,reply.address),ink,{actor:Emphasis.Speech.colour(actor,game)},16)
	if reply.get("filed",false):
		Emphasis.paragraph(rows,"Filed in Journal → Threads",ink,{"Journal → Threads":ITEMS},16)

static func responses(game, actor: String, reply: Dictionary) -> Dictionary:
	if not game.Ninth.active(game) or reply.get("knowledge","") != "lantern/till" or actor != "Otto Pines" or not eligible(game,actor): return {}
	if game.Ninth.record(game).get("till_reply","") != "": return {}
	var choices := {"keep":"Say you don’t know what they wanted."}
	if game.Ninth.Knowledge.learned(game,"lantern/tags"):
		choices["correct"] = "Say the till was untouched. Tell Otto about the launch tag."
		choices["mislead"] = "Say you saw them leave on a goods train."
	return choices

static func respond(game, actor: String, reply: Dictionary, choice: String) -> Dictionary:
	if not responses(game,actor,reply).has(choice): return {}
	var before: Dictionary = game.profile.duplicate(true)
	var plot: Dictionary = game.Ninth.record(game)
	var knowledge = game.Ninth.Knowledge
	plot.till_reply = choice
	var line := "Fair enough. I’ve got enough people telling me they saw things they didn’t."
	if choice == "correct":
		var original: Array = knowledge.sources(game,"lantern/tags")
		knowledge.receive(game,"lantern/tags",original[0].source,"private conversation",actor,"reported","player")
		knowledge.queue(game,"lantern/tags",actor,"Lionel Ash","staff conversation")
		line = "Then they had a particular thing in mind. I’ll tell Lionel to stop warning the doorman about the money. He can put his attention back on the band."
	elif choice == "mislead":
		knowledge.receive(game,"rumour/player_launch","Player","private conversation",actor,"unverified","player")
		knowledge.queue(game,"rumour/player_launch",actor,"Lionel Ash","staff conversation")
		line = "The goods line? I’ll tell Lionel. He knows one of the early-shift men. He can ask if they saw anything."
	if game.save() == OK: return {"line":line}
	game.profile = before
	game.capture_snapshot()
	return {"line":"Couldn’t save that conversation. Try again.","knowledge":reply.knowledge}
