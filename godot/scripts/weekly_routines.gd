extends RefCounted

const Week = preload("res://scripts/harbour_week.gd")
const Circuit = preload("res://scripts/circuit_inquiry.gd")
const Speech = preload("res://scripts/spoken_text.gd")
const Staff = preload("res://data/venue_staff.json")
const Town = preload("res://scripts/harbour_visits.gd")
const GODS := ["Azathoth","Cthulhu","Nyarlathotep","Shub-Niggurath","Ubbo-Sathla","Yog-Sothoth"]
# Monday through Sunday. A dash is a private evening, with no public appearance.
# Public and private staff work the opening nights of the house in venue_staff.json.
const WEEK := {
	"Nell":"cellar cellar cellar asylum cellar cellar -",
	"Kit":"boiler cellar asylum boiler cellar - boiler",
	"Rook":"cellar boiler billiards lock-in - billiards -",
	"Ellis":"boiler - jazz lock-in boiler - carriage",
	"Iona":"speakeasy - billiards jazz cellar speakeasy -",
	"Vale":"carriage carriage vault - carriage - carriage",
	"Sable":"casino - salon casino vault salon -",
	"Quinn":"vault boiler vault vault - casino -",
	"Celeste":"salon casino penthouse - salon casino penthouse",
	"Len":"lock-in - lock-in lock-in salon salon -",
	"Mara":"lock-in - lock-in lock-in - lock-in lock-in",
	"June":"jazz speakeasy salon jazz jazz salon -",
	"The Host":"host - - host - host host",
	"Alice Dyer":"cellar carriage cellar casino carriage cellar carriage",
	"Ruth Dyer":"penthouse casino penthouse - casino casino penthouse",
	"Elias Vane":"cellar casino salon casino cellar salon casino",
	"Beatrice Pike":"cellar cellar cellar cellar cellar cellar -",
	"Ambrose Flint":"boiler boiler - boiler boiler - boiler",
	"Connie Reed":"billiards - billiards - billiards billiards billiards",
	"Hester Bloom":"speakeasy speakeasy - speakeasy speakeasy speakeasy -",
	"Lionel Ash":"jazz - jazz jazz jazz jazz -",
	"Enid Rusk":"carriage carriage carriage - carriage - carriage",
	"Marcel Finch":"casino casino - casino casino casino casino",
	"Sylvia Crane":"penthouse - penthouse - penthouse - penthouse",
	"Dorian Quill":"vault vault vault vault vault - -",
	"Hettie Pike":"cellar cellar cellar - cellar cellar -",
	"Dev Malik":"billiards - billiards - billiards billiards billiards",
	"Mabel Reed":"speakeasy speakeasy - speakeasy speakeasy speakeasy -",
	"Julian Bellis":"town_cinema - salon town_cinema town_cinema town_cinema -",
	"Cellar cashier":"cellar cellar cellar cellar cellar cellar -",
	"The conductor":"carriage carriage carriage - carriage - carriage",
	"The purser":"carriage carriage carriage - carriage - carriage",
	"Tram schoolgirl":"billiards cellar - - cellar billiards -",
	"Palace clerk":"vault vault vault vault vault - -",
	"Gallery porter":"asylum asylum - asylum asylum asylum asylum",
	"Asylum cornet player":"asylum - asylum asylum asylum asylum -",
	"Nora Pym":"asylum asylum - asylum asylum asylum asylum",
	"Odette Bell":"jazz - jazz jazz jazz jazz -",
	"Leon Bellamy":"jazz - jazz jazz jazz jazz -",
	"Keeper":"service_stair - service_stair service_stair - service_stair service_stair",
	"Jeanette Voerman":"asylum - - asylum - - -",
	"Therese Voerman":"- - asylum - - - asylum",
	"Nikola Tesla":"- town_tesla - town_tesla - - town_tesla",
	"H. P. Lovecraft":"town_press - town_press - - town_press -",
	"May Salter":"town_whaling - town_whaling town_whaling - town_whaling -",
	"Mae Orr":"town_wire carriage town_wire - town_wire - town_wire",
	"Osric Bell":"carriage carriage carriage cellar carriage cellar carriage",
	"Maris Venn":"jazz speakeasy salon speakeasy jazz salon -",
	"Gideon Slate":"billiards casino billiards - salon casino billiards",
	"Ida Knuckles":"boiler boiler lock-in speakeasy casino speakeasy boiler",
	"Cress Vale":"cellar casino lock-in lock-in cellar casino -",
	"Vera Lark":"town_hotel town_hotel town_hotel speakeasy penthouse town_hotel town_hotel",
	"Silas Wick":"carriage town_light penthouse town_light jazz town_light town_light",
	"Elspeth Vane":"vault boiler vault host vault host boiler",
	"Milo Chen":"cellar cellar jazz speakeasy jazz cellar -",
	"Agnes Roe":"boiler boiler billiards vault casino billiards boiler",
	"Otto Pines":"billiards casino billiards host casino host billiards",
	"Bea Finch":"carriage carriage vault lock-in carriage lock-in carriage",
	"Hollis Park":"salon vault billiards vault salon billiards -",
	"Ren Navarro":"jazz carriage penthouse jazz speakeasy jazz carriage",
	"Juno Maddox":"town_ward town_ward carriage town_ward boiler town_ward lock-in",
	"Edwin Glass":"town_reading town_reading town_reading lock-in town_reading host town_reading",
	"Marnie Flint":"vault vault vault vault vault - boiler",
	"Lev Solano":"cellar casino vault casino vault cellar casino",
	"Odette March":"jazz - salon jazz salon host host",
	"Moss Calder":"boiler carriage cellar boiler carriage casino carriage",
	"Iris Dune":"vault vault lock-in host vault lock-in host",
	"Suri Bellweather":"penthouse speakeasy penthouse host speakeasy host penthouse"
}

# Performance evenings. On other scheduled nights musicians can talk between sets.
const PERFORMANCES := {
	"Nora Pym":["asylum",[1,4],"Nora is in the middle of her cornet solo."],
	"Asylum cornet player":["asylum",[0,5],"Frank has both hands up to bring the brass in."],
	"June":["jazz",[3],"June is at the piano for the second set."],
	"Ren Navarro":["jazz",[5],"Ren has stepped up to the microphone for the next number."],
	"Leon Bellamy":["jazz",[2],"Leon has his trumpet to his lips for the band's next chorus."],
	"Lionel Ash":["jazz",[2],"Lionel is on the bandstand conducting the second set."],
	"Odette Bell":["jazz",[5],"Odette is playing her Saturday set. Try another evening between bookings."],
}
# The Observatory opens every evening. On its two relief nights staff come up
# from the Host's rooms while their regular house is closed.
const RELIEF_SHIFTS := {
	"observatory":{"bar":{1:"Alma Veil"},"server":{2:"Sid Moss"}}
}
# Supper away from a staff member's usual post on the house's closing night.
const SUPPER_VISITS := {"Rosa Wake":{3:"host"}}
static var tables: Dictionary = {}
static var rosters: Dictionary = {}
static var staff_names: Dictionary = {}

static func _tables() -> Dictionary:
	if not tables.is_empty(): return tables
	for actor: String in WEEK: tables[actor] = WEEK[actor].split(" ")
	for room: String in Staff.data:
		var site := room
		for district in Circuit.ROOMS.size():
			if Circuit.ROOMS[district][0] == room: site = Circuit.DISTRICTS[district][0]
		for venue: String in Circuit.ANNEXES:
			if Circuit.ANNEXES[venue][0] == room: site = venue
		var days := PackedStringArray()
		for day in 7:
			days.append(site if not Week.HOURS.has(site) or day in Week.HOURS[site] else "-")
		for role in ["bar","server"]:
			tables[Staff.data[room][role]] = days.duplicate()
			staff_names[Staff.data[room][role]] = true
	for room: String in RELIEF_SHIFTS:
		for role: String in RELIEF_SHIFTS[room]:
			for day: int in RELIEF_SHIFTS[room][role]:
				tables[Staff.data[room][role]][day] = "-"
				tables[RELIEF_SHIFTS[room][role][day]][day] = room
	for actor: String in SUPPER_VISITS:
		for day: int in SUPPER_VISITS[actor]:
			tables[actor][day] = SUPPER_VISITS[actor][day]
	return tables

static func key(actor: String) -> String:
	if actor == "Vivienne Voerman": return "Jeanette Voerman"
	if actor == "Adeline Voerman": return "Therese Voerman"
	if _tables().has(actor): return actor
	return Speech.actor_key(actor)

static func post(game, actor: String, night: int) -> String:
	return all(game,night).get(key(actor),"")

static func all(game, night: int) -> Dictionary:
	var persona: String = game.persona_name() if game != null and not game.persona_id().is_empty() else ""
	var day := Week.weekday(night)
	var week: Dictionary = rosters.get_or_add(persona,{})
	if week.has(day): return week[day]
	var result := {}
	for actor: String in _tables():
		var site: String = tables[actor][day]
		result[actor] = "" if site == "-" else site
	# A colleague covers their former post on playable-origin runs.
	for town: String in Town.RELIEF:
		if persona == Town.sites[town].actor and result.get(persona,"") == "town_"+town:
			result[Town.RELIEF[town]] = "town_"+town
	result.make_read_only()
	week[day] = result
	return result

static func working(game, actor: String, night: int) -> bool:
	var who := key(actor)
	if game != null and who == "Edna Spur" and game.NightMail.coastal_trip(game,night): return true
	var site := post(game,who,night)
	if site.is_empty(): return false
	if staff_names.has(who): return SUPPER_VISITS.get(who,{}).get(Week.weekday(night),"") != site
	if not busy_reason(game,who,night,site).is_empty(): return true
	if site.begins_with("town_"):
		var district := site.trim_prefix("town_")
		return Town.sites.get(district,{}).get("actor","") == who or Town.RELIEF.get(district,"") == who
	return false

static func resident_home(game, actor: String, night: int) -> bool:
	if working(game,actor,night): return false
	var site := post(game,actor,night)
	if site.is_empty(): return true
	# A regular with a public appearance every night spends one leisure night at home.
	var first := night - Week.weekday(night)
	var leisure: Array[int] = []
	for day in 7:
		if post(game,actor,first+day).is_empty(): return false
		if not working(game,actor,first+day): leisure.append(day)
	return not leisure.is_empty() and Week.weekday(night) == leisure[key(actor).hash() % leisure.size()]

static func busy_reason(game,actor: String,night: int,site: String) -> String:
	var who := key(actor)
	if not PERFORMANCES.has(who): return ""
	var performance: Array = PERFORMANCES[who]
	if site == performance[0] and Week.weekday(night) in performance[1] and post(game,actor,night) == site:
		return performance[2]
	return ""


static func duty_actor(_game,room: String,role: String,night: int) -> String:
	if not Staff.data.has(room) or not Staff.data[room].has(role): return ""
	return RELIEF_SHIFTS.get(room,{}).get(role,{}).get(Week.weekday(night),Staff.data[room][role])
