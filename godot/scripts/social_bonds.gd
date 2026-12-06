extends RefCounted

const CAST = preload("res://data/relationship_cast.json")
const Speech = preload("res://scripts/spoken_text.gd")
const NAMES = Speech.PERSONAL_NAMES
static func actor_key(actor: String) -> String:
	return Speech.actor_key(actor)

static func details(actor: String) -> Dictionary:
	return CAST.data.get(actor_key(actor),{})

static func sex(game) -> String:
	if not game.persona_id().is_empty(): return details(game.persona_name()).get("sex","")
	return game.profile.get("registered_sex",game.backstories.avatar_sex(int(game.profile.get("registry_portrait",-1))))

static func compatible(game, actor: String) -> bool:
	var person := details(actor)
	var player_sex := sex(game)
	return player_sex in ["male","female"] and not person.is_empty() and person.get("romance",true) and (person.get("bisexual",false) or person.sex != player_sex)

static func refuses(game, actor: String) -> bool:
	return not details(actor).is_empty() and not game.is_classic() and game.relationship_value(actor) <= 1

static func refusal(game, actor: String) -> String:
	if actor == "June" and game.Ninth.active(game) and game.Ninth.record(game).has("bereaved_introduction") and refuses(game,actor):
		return "I put your name down as my guest. I’ve taken it back. The women there can speak for themselves. Please let me get on with my work."
	var lines: Array = details(actor).get("refusal",[])
	if not lines.is_empty():
		if game.relationship_value(actor) > 0: return lines[0]
		if lines.size() > 1: return lines[1]
		return lines[0] + (" The clerk can answer for me now." if details(actor).get("manner") == "guarded" else " I’ve told the house I won’t play you.")
	match details(actor).get("manner"):
		"open": return "There’s no chair for you beside me tonight."
		"measured": return "We’ve finished our business. Good evening."
		"guarded": return "Anything you need from me can go through the clerk."
	return "Find another table. I’ve nothing to say to you."

static func setback(game, actor: String) -> String:
	if not refuses(game,actor): return ""
	var person := details(actor)
	if game.relationship_value(actor) == 0 and person.manner == "guarded":
		return "The clerk handles all correspondence now."
	return "They have withdrawn their help."

static func can_make_amends(game, actor: String) -> bool:
	if game.apartment().get("relationships",{}).get(actor,{}).get("apology","") in ["pending","declined"]: return false
	return game.story_available() and refuses(game,actor) and game.patron_available(actor,game.backstories.ids.get(actor,"")) and not game.Household.distant(game,actor) and not (actor == "Mara" and game.circuit_file().get("kitchen_promise","") == "broken")

static func deliver_apologies(game) -> void:
	var home: Dictionary = game.apartment()
	var posts: Dictionary = {}
	for actor: String in home.get("relationships",{}):
		var record: Dictionary = home.relationships[actor]
		if record.get("apology","") != "pending" or home.night <= record.amends_night: continue
		var key := "steward_apology_"+actor
		if not game.patron_available(actor,game.backstories.ids.get(actor,"")):
			record.apology = "returned"
			home.mail[key] = ["Steward · Returned envelope","I couldn’t deliver your letter to %s. The seal is intact." % actor]
		else:
			if posts.is_empty(): posts = game.NightRoster.bookings(game)
			if game.NightRoster.location(posts,actor).is_empty(): continue
			var estranged: bool = game.Household.distant(game,actor) or (actor == "Mara" and game.circuit_file().get("kitchen_promise","") == "broken")
			var accepted: bool = game.relationship_value(actor) > 0 and not estranged
			record.apology = "accepted" if accepted else "declined"
			var note := "I read your letter. Next time we meet, you can come over and speak to me." if accepted else refusal(game,actor)
			if accepted and actor == "June" and game.Ninth.june_reserves_her_word(game):
				note = "The steward brought your letter between sets. I’ll speak to you again. I haven’t put your name back on my list at the family drawers. That will take longer."
			home.mail[key] = [actor+" · Your letter",note+" — "+actor]
			if accepted: record.value = maxi(2,game.relationship_value(actor))
		home.read.erase(key)
