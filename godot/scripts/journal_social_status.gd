extends RefCounted

const Choices = preload("res://scripts/journal_quest_state.gd")
const Rumours = preload("res://scripts/rumours.gd")

# An invitation to a future event remains open while the owner is preparing it.
# Only the receiving system's final outcome closes the journal entry.
static func status(game: CassinoCampaign,key: String,item: Dictionary) -> String:
	if item.get("archived_status","") != "": return item.archived_status
	if not item.get("requests",[]).is_empty(): return ""
	var home := game.apartment()
	match key:
		"railway_pass":
			if game.Evening.book(game).has("request_closed"): return "Closed"
			return "Completed" if home.read.has("arches_pass") else ""
		"night_mail":
			var job := game.NightMail.book(game)
			if job.has("request_closed"): return "Closed"
			return "Completed" if job.get("settled",false) and (job.has("findings") or home.read.has("purser_cutting")) else ""
		"blue_note","blue_note_reference":
			var job := game.BlueNote.book(game)
			if job.has("request_closed"): return "Closed"
			if key == "blue_note" and job.has("findings"): return "Completed"
			if job.has("recovered") and not job.recovered: return "Closed" if home.read.has("blue_programme") else ""
			if job.get("filed",false) and game.circuit_room(game.BlueNote.ROUTES[job.route].district,job.color).wins > 0: return "Completed"
		"band_receipts": return "Completed" if game.profile.get("band_voucher_paid",false) else ""
		"sail_loft": return "Completed" if game.SailLoft.book(game).get("shown",false) else ""
		"mercy_ann": return "Completed" if game.Week.wharf_record(game).has("resolved") else ""
		"local_introductions": return "Completed" if Rumours.local_contacts(game).is_empty() else ""
		"elsie": return "Completed" if game.Harbour.book(game).has("scored") else ""
		"threshold": return "Completed" if home.read.has("receipt") else ""
		"antwerp_sheet": return "Completed" if game.profile.get("score_puzzles",{}).get(game.Overseas.POSTAL_ID,{}).get("solved",false) else ""
		"orleans_request": return "Completed" if game.Overseas.book(game).has("broadcast") else ""
	if key.begins_with("variant_"):
		return "Completed" if home.get("variant_wins",{}).has(key.trim_prefix("variant_")) else ""
	if key.begins_with("commission/"):
		return "Completed" if Choices.commission(game,key).get("done",false) else ""
	if key.begins_with("challenge/"):
		var event: Dictionary = game.progress(game.state.color).events.get(key.trim_prefix("challenge/"),{})
		match event.get("status",""):
			"completed": return "Completed"
			"resolved","expired","ignored","abandoned": return "Closed"
	if key.begins_with("appointment/"):
		var lead := Choices.appointment(game,key)
		match lead.get("status",""):
			"complete": return "Completed"
			"missed","declined","broken": return "Closed"
	if key.begins_with("guide/"):
		return "Completed" if game.circuit_file().get("guide_talks",{}).get(key.trim_prefix("guide/"),[]).size() == 3 else ""
	if key.begins_with("friendly/"):
		var who := key.trim_prefix("friendly/")
		if game.profile.get("private_prizes",{}).has(who): return "Completed"
	if key.begins_with("guest/"):
		var id := key.trim_prefix("guest/")
		if game.Asylum.snubs(game,id): return "Closed"
		if game.guests.book(game).wins.has(id): return "Completed"
	if key.begins_with("ash_") and game.Following.SETTINGS.has(key.trim_prefix("ash_")):
		var decisions: Dictionary = game.Following.book(game).get("settings",{})
		if decisions.has(key.trim_prefix("ash_")): return "Completed" if decisions[key.trim_prefix("ash_")] else "Closed"
	if key.begins_with("request/ash_"):
		match game.Following.status(game,key.trim_prefix("request/ash_")):
			"done": return "Completed"
			"ignored","expired","declined": return "Closed"
	if key.begins_with("request/fan_fixture_"):
		var who := key.trim_prefix("request/fan_fixture_")
		var fan: Dictionary = game.Following.Supporters.record(game,who)
		match fan.get("bond",""):
			"retired","hurt": return "Closed"
			"cordial": return "Completed"
			"member":
				if not fan.has("dispatch"):
					for site: String in game.Following.Supporters.AWAY[who]:
						if site not in fan.get("visited",[]) or not home.read.has("fan_away_"+who+"_"+site): return ""
					return "Completed"
	if key.begins_with("regular/"):
		match game.Following.phase(game,key.trim_prefix("regular/")):
			"romance","friend": return "Completed"
			"professional","date_declined","private": return "Closed"
	if key.begins_with("shared_evening/"):
		var who := key.trim_prefix("shared_evening/")
		if game.Household.evening_request(game,who).get("status","") == "kept": return "Completed"
		if game.Household.resident(game) != who: return "Closed"
	return ""

static func restore(game: CassinoCampaign,threads: Dictionary) -> void:
	var home := game.apartment()
	if not threads.has("local_introductions") and home.read.has("local_introductions") and home.mail.has("local_introductions") and Rumours.local_contacts(game).is_empty():
		file(threads,"local_introductions","People to ask","Apartment post","You followed the introductions and recorded the addresses.","Completed")
	if not threads.has("elsie") and game.Harbour.book(game).has("scored"):
		file(threads,"elsie","Elsie’s first score slate","Hettie Pike · Copper Cellar","You kept the score for Elsie’s first capture.","Completed")
	var seen: Dictionary = game.circuit_file().get("journal_read",{})
	var wallet := game.progress(game.state.color)
	for key: String in wallet.events:
		var event: Dictionary = wallet.events[key]
		if event.get("status","") in ["pending","quest","quiet"] or not event.has("speaker") or not event.has("title"): continue
		var challenge := "challenge/"+key
		if seen.has(challenge) and not threads.has(challenge):
			file(threads,challenge,event.title,event.speaker,event.get("outcome","The challenge ended."),"Closed")
		var request := "request/"+str(event.speaker)+" wants a word · "+str(event.title)
		if seen.has(request) and not threads.has(request) and not seen.has(challenge):
			file(threads,request,event.title,event.speaker,event.get("outcome","The opportunity passed."),"Closed" if event.get("status","") in ["expired","ignored"] else "Filed")
	for table: Dictionary in game.social_log().get("tables",{}).values():
		var event: Dictionary = table.get("event",{})
		if event.is_empty() or event.has("lead") or not event.has("title") or event.get("status","") == "pending": continue
		var who := game.social_actor(event.actor)
		var key := "request/"+who+" wants a word · "+str(event.title)
		if seen.has(key) and not threads.has(key):
			file(threads,key,event.title,who,event.get("outcome","The opportunity passed."),"Closed" if event.get("status","") in ["expired","ignored"] else "Filed")

static func file(threads: Dictionary,key: String,title: String,source: String,account: String,outcome: String) -> void:
	threads[key] = {"title":title,"parts":[[source,account]],"requests":[],"archived_status":outcome}
