extends RefCounted

# Rebuild acquired records even when the interaction that created them is over.
static func restore(game: CassinoCampaign,threads: Dictionary) -> void:
	if not game.Ninth.active(game): return
	var tea: Dictionary = game.CellarLife.tea(game)
	match tea.get("date",""):
		"friends": _restore(threads,"cellar_tea","Tea after closing","Beatrice Pike · Copper Cellar","You had tea with Beatrice upstairs and decided to stay friends.")
		"together": _restore(threads,"cellar_tea","Tea after closing","Beatrice Pike · Copper Cellar","Over tea upstairs, you and Beatrice agreed to start seeing each other.")
	var pier: Dictionary = game.CellarLife.record(game,"pier")
	var account := ""
	match pier.get("stage",""):
		"date": account = "You met Nell at Sunset Pier and agreed to see each other again."
		"friend": account = "You walked with Nell at Sunset Pier and agreed to stay friends."
		"missed":
			account = "You missed the evening you had arranged with Nell at Sunset Pier."
			if game.CellarLife.can_make_pier_amends(game):
				account += " Ask Nell at the Copper Cellar whether she can meet you another Sunday."
	if account != "": _restore(threads,"nell_pier","A walk to Sunset Pier","Nell · Sunset Pier",account)
	if game.Tide.book(game).has("widows_light") and game.Ninth.record(game).get("town",{}).has("light"):
		var watch: String = game.Town.host(game,"light")
		_restore(threads,"widows_light","The light offshore",watch+" · Widow’s Light","You and %s found the same bearing in the watch log six years earlier." % watch)

static func _restore(threads: Dictionary,key: String,title: String,source: String,body: String) -> void:
	if not threads.has(key):
		threads[key] = {"title":title,"parts":[[source,body]],"requests":[]}

static func status(game: CassinoCampaign,key: String,item: Dictionary) -> String:
	if not item.get("requests",[]).is_empty(): return ""
	if item.has("witness"):
		var id: String = item.witness
		var commission: String = game.statements.record(game,id).get("commission","")
		if commission == "carrying" or game.statements.Reckonings.scene(game,id) != "": return ""
		# An earned maker reference still leads to a rematch even after the deposition.
		if game.circuit_file().get("champion_references",{}).has(id) and not game.champion_leads(id).is_empty(): return ""
		match game.statements.case_status(game,id):
			"completed": return "Completed"
			"failed","abandoned": return "Closed"
		return ""
	if game.Town.sites.has(key):
		match game.Town.record(game,key).get("stage",0):
			3: return "Completed"
			-1: return "Closed"
		return ""
	if key.begins_with("tide/"):
		var i := key.trim_prefix("tide/").to_int()
		return "Completed" if game.Tide.book(game).steps[i] == 5 else ""
	match key:
		"kitchen_names":
			if game.circuit_file().get("reckonings",{}).get("mara",{}).get("scene","") == "mara/broken": return "Completed"
			if game.statements.Reckonings.scene(game,"mara") != "mara/broken": return "Closed"
		"district_records":
			if not game.Ninth.active(game) and game.inquiry().get("12","") == "witness": return "Completed"
		"observatory": return "Completed" if game.Tide.book(game).round == game.Tide.FIELD.size() else ""
		"widows_light": return "Completed" if game.Tide.book(game).has("widows_light") else ""
		"asylum":
			if game.Asylum.barred(game): return "Closed"
			var club := game.Asylum.book(game)
			if club.has("declined") or club.get("proprietor_fixture",{}).get("beat",0) == 2: return "Completed"
		"lantern_raid":
			if game.Ninth.active(game):
				if game.lantern_closed() or game.sealed_lantern_deck() == game.state.color: return ""
				return "Completed" if game.Ninth.record(game).choices.has("speakeasy") else ""
			return "Completed" if game.apartment().get("lantern_door_receipt",false) else ""
	if not game.Ninth.active(game): return ""
	var plot := game.Ninth.record(game)
	match key:
		"ninth_seat": return "Completed" if plot.has("ending") else ""
		"receiver_bulletin": return "Completed" if plot.has("receiver_returned") else ""
		"ward_patient": return "Completed" if plot.get("town",{}).has("ward") else ""
		"last_carriage":
			match game.Ninth.LastCarriage.book(game).get("stage",""):
				"resolved": return "Completed"
				"failed","declined","abandoned","expired","cancelled","withdrawn": return "Closed"
		"cutting_shed":
			match game.Ninth.shed_offer(game).get("stage",""):
				"resolved": return "Completed"
				"independent","withdrawn": return "Closed"
		"cellar_bus":
			match game.CellarLife.record(game,"bus").get("stage",""):
				"settled": return "Completed"
				"closed","withdrawn": return "Closed"
		"cellar_stool","cellar_fellowship": return "Completed" if game.CellarLife.record(game,key.trim_prefix("cellar_")).has("choice") else ""
		"cellar_supper": return "Completed" if game.CellarLife.supper(game).has("choice") else ""
		"cellar_tea": return "Completed" if game.CellarLife.tea(game).get("date","") in ["friends","together"] else ""
		"nell_pier":
			var pier := game.CellarLife.record(game,"pier")
			if pier.get("stage","") in ["date","friend"]: return "Completed"
			if pier.get("stage","") == "missed" and pier.get("rescheduled",false): return "Closed"
		"knowledge/find_len":
			if plot.choices.has("carriage"): return "Filed"
		"knowledge/finch_exhibition": return "Filed" if plot.choices.has("casino") else ""
		"knowledge/observatory": return "Filed" if plot.choices.has("penthouse") and plot.choices.has("vault") else ""
		"knowledge/palace_repeat": return "Filed" if plot.has("ending") else ""
		"tide_light","knowledge/june_memories","knowledge/night_mail": return "Filed"
	return ""
