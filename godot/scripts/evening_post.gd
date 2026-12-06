extends RefCounted

# A first-circuit title brings its official reference straight home. The
# neighbours' letters travel with the evening collection on subsequent days.
static func paced(game) -> bool:
	return game.Ninth.active(game) and game.apartment().has("first_title_post_night")

static func send(game, key: String, letter: Array) -> void:
	var home: Dictionary = game.apartment()
	if home.mail.has(key): return
	if not paced(game):
		home.mail[key] = letter
		return
	home.get_or_add("waiting_post",{}).get_or_add(key,letter)

static func deliver(game) -> void:
	var home: Dictionary = game.apartment()
	var waiting: Dictionary = home.get("waiting_post",{})
	if waiting.is_empty() or home.night <= home.first_title_post_night or home.get("optional_delivery_night",-1) == home.night: return
	for key in waiting.keys():
		var letter: Array = waiting[key]
		waiting.erase(key)
		if home.mail.has(key): continue
		if str(key).begins_with("stand_"):
			var who: String = str(key).trim_prefix("stand_")
			if game.Following.book(game).people.has(who):
				letter = [who+" · From the rail","I wrote this down before you two met. I’m sending it along for your scrapbook. — The circuit desk\n\n"+str(letter[1])]
		home.mail[key] = letter
		home.optional_delivery_night = home.night
		return
