extends RefCounted

const SITE := "carriage"
const TITLE := "The Last Carriage"

static func book(game) -> Dictionary:
	return game.Ninth.record(game).get("last_carriage",{})

static func contact(game, actor: String) -> bool:
	return game.patron_available(actor) and not game.Social.refuses(game,actor) and not game.Household.distant(game,actor)

static func offer(game) -> bool:
	if not game.Ninth.active(game): return false
	var choices: Dictionary = game.Ninth.record(game).choices
	if choices.get("salon","") != "stand_with_nell" or choices.get("carriage","") not in ["save_alice","leave_train"]: return false
	if not book(game).is_empty() or game.circuit_person("Len").status != "missing":
		return false
	if not contact(game,"Nell") or not contact(game,"June"): return false
	var nights: Array[int] = []
	var tonight: int = game.apartment().night
	for night in range(tonight+1,tonight+8):
		if game.Week.open(SITE,night):
			nights.append(night)
			if nights.size() == 2: break
	game.Ninth.record(game).last_carriage = {"stage":"waiting","nights":nights}
	return true

static func scheduled(game) -> bool:
	if not game.Ninth.active(game): return false
	var quest := book(game)
	return quest.get("stage","") in ["offered","accepted"] and game.apartment().night in quest.nights

static func at_platform(game) -> bool:
	return scheduled(game) and game.venue().id == SITE and not game.state.get("practice",false) and not game.match_in_progress() and contact(game,"Nell") and game.at_night_post("Nell",SITE)

static func railway_help(game) -> bool:
	return contact(game,"Enid Rusk") and game.at_night_post("Enid Rusk",SITE) and game.NightRoster.busy(game,"Enid Rusk",SITE).is_empty() and (game.Ninth.return_signal_known(game) or game.relationship_value("Enid Rusk") >= 8)

static func objective(game) -> String:
	if not game.Ninth.active(game): return ""
	var quest := book(game)
	match quest.get("stage",""):
		"waiting":
			return "Check the apartment post after resting. Nell will write when the station confirms the stop."
		"offered","accepted":
			var next := 0
			for night: int in quest.nights:
				if night >= game.apartment().night:
					next = night
					break
			if next == 0: return "The second opening has passed. Rest to hear what happened at the platform."
			if not contact(game,"Nell"): return "Wait for word from the station. Nell can no longer meet you."
			if next == game.apartment().night:
				if not game.at_night_post("Nell",SITE):
					if next < quest.nights.back(): return "Nell is elsewhere tonight. Meet her at the far platform on night %d." % quest.nights.back()
					return "Nell cannot make the last stop tonight. Rest to hear from the station."
				var lead := "Nell is waiting on the Night Mail platform. Go to the Night Mail through the World Map and choose Platform appointment before taking a seat."
				if not railway_help(game):
					if next == quest.nights.back():
						lead += " At this last stop the train is moving too fast to board without Enid and the crew."
					elif game.Ninth.record(game).stability >= 4:
						lead += " Tonight you still have a chance to board with Nell."
					else:
						lead += " You’re struggling to judge the step. Train staff can help if you know their return signal or Enid trusts you."
				return lead
			return "Nell plans to look for Len at the Night Mail on night %d. Check the World Map after resting." % next
	return ""

static func before_rest(game) -> void:
	if not scheduled(game) or not contact(game,"Nell") or not game.at_night_post("Nell",SITE): return
	var quest := book(game)
	var attempted: Array = quest.get_or_add("nell_searches",[])
	attempted.append(game.apartment().night)

static func rested(game) -> void:
	var quest := book(game)
	if quest.is_empty() or quest.get("stage","") not in ["waiting","offered","accepted"]: return
	if game.apartment().night > quest.nights.back():
		finalize(game,"expired")
	elif quest.stage == "waiting" and game.apartment().night >= quest.nights.front():
		if not contact(game,"Nell"):
			finalize(game,"cancelled")
			return
		quest.stage = "offered"
		game.apartment().mail[letter_key(game)] = ["Nell · The last carriage","June found the time in an old band call. The Night Mail stops by the far lamp on nights %d and %d. I’ll wait on the platform. Leave the public table alone until we’ve spoken. If Len’s there, I want him to know we came for him. — Nell" % [quest.nights[0],quest.nights[1]]]

static func letter_key(game) -> String:
	return "ninth_last_carriage_"+str(game.state.color)

static func accept(game) -> bool:
	if not at_platform(game) or book(game).stage != "offered": return false
	book(game).stage = "accepted"
	return true

static func resolve(game, choice: String) -> bool:
	if not at_platform(game): return false
	if choice == "withdraw":
		finalize(game,"declined" if book(game).stage == "offered" else "abandoned")
		return true
	if book(game).stage != "accepted" or choice not in ["signal","board"]: return false
	if choice == "signal" and not railway_help(game): return false
	var plot: Dictionary = game.Ninth.record(game)
	if choice == "signal":
		if not game.Ninth.return_signal_known(game):
			game.Ninth.Knowledge.receive(game,"rail/return_signal","Enid Rusk","instructions at the far platform","player","firsthand")
		plot.stability = maxi(0,plot.stability-1)
		finalize(game,"recovered_with_crew")
	elif plot.stability >= 4 and game.apartment().night == book(game).nights.front():
		plot.stability -= 3
		finalize(game,"recovered_by_player")
	else:
		plot.stability = maxi(0,plot.stability-1)
		finalize(game,"failed")
	return true

static func finalize(game, outcome: String) -> void:
	var quest := book(game)
	var reports := {
		"recovered_with_crew":"Enid answers your signal and holds the far door. Len hears Nell count the stops by name. He climbs onto the platform with his scorebook still in his hand.",
		"recovered_by_player":"You reach Len before the far door shuts. He hands you his scorebook so he can get both hands onto the rail. Nell gets him onto the platform. You have to sit on the paving until you can count the lamp posts again.",
		"failed":"You take the far step. For a moment you cannot see which way it goes. Nell pulls you onto the platform and the door closes on Len’s voice. The station staff do not expect that opening to return.",
		"declined":"You told Nell you couldn’t join the search. She stayed by the lamp after you left. Len is still missing.",
		"withdrawn":"You withdrew from the search for Len. Nell has cancelled your meeting at the platform.",
		"abandoned":"Nell stays by the lamp after you step away. The station clears the platform at the last bell. Len remains missing.",
		"expired":"The station’s closure notice lists both stops. No passenger got off the closed carriage. The crew took the far platform out of use and Len remains missing.",
		"cancelled":"The meeting was cancelled before a search could start. Nobody has brought Len back.",
	}
	quest.stage = "resolved" if outcome.begins_with("recovered") else outcome
	quest.outcome = outcome
	quest.report = reports[outcome]
	if outcome == "expired":
		var searches: Array = quest.get("nell_searches",[])
		if searches.size() == 1:
			quest.report = "The station clerk saw Nell by the far lamp on night %d. She called Len’s name before the crew closed the gate. Nobody got off at either stop. Len is still missing." % searches[0]
		elif searches.size() > 1:
			quest.report = "The station clerk saw Nell wait by the far lamp at both stops. She called for Len before the crew closed the gate. Nobody got off. Len is still missing."
	if quest.stage == "resolved":
		game.circuit_person("Len").status = "alive"
		game.Ninth.Knowledge.receive(game,"len/second_rescue","The Night Mail platform","direct observation","player","firsthand")
		game.change_relationship("Nell",1)
		if outcome == "recovered_with_crew": game.change_relationship("Enid Rusk",1)
	var title := "Station office · The closed platform"
	if outcome in ["expired","failed","declined","abandoned","withdrawn","cancelled"]:
		game.apartment().mail["ninth_last_carriage_result_"+game.state.color] = [title,quest.report]
