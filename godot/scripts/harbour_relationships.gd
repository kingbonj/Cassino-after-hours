extends RefCounted

# Apartments already live together in the save, including inactive careers.
# Use their original agreements as the source of truth. Never key ownership by
# a display name: the registered player can even have the same name as an NPC.
const FAMILY := "asylum"
const SISTERS := ["Jeanette Voerman","Therese Voerman"]

static func player_key(id: String) -> String:
	return "player/"+id

static func npc_key(game, who: String) -> String:
	if who in SISTERS: return FAMILY
	if game.backstories.ids.has(who): return player_key(game.backstories.ids[who])
	return "npc/"+who

static func player_name(game, id: String) -> String:
	if id!="": return game.social_actor(id)
	var name: String=game.profile.get("player_name","You")
	return "the harbour champion" if name=="You" else name

static func courtship(person: Dictionary) -> String:
	return person.get("courtship",person.get("bond",""))

static func set_courtship(game,who: String,person: Dictionary,status: String) -> void:
	if who in game.Following.Supporters.FANS: person.courtship = status
	else: person.bond = status

static func agreements(game) -> Array:
	var list := []
	var homes: Dictionary = game.profile.get("apartments",{})
	for id: String in homes:
		var home: Dictionary = homes[id]
		var club: Dictionary = home.get("asylum",{})
		if (game.Asylum.household_turned(home) or club.has("film")) and not club.get("estranged",false):
			list.append({"owner":id,"other":FAMILY,"kind":"family","name":"the Voermans","pending":club.has("film")})
		var resident: String = home.get("household",{}).get("resident","")
		if resident!="":
			list.append({"owner":id,"other":npc_key(game,resident),"kind":"home","name":resident})
		for who: String in home.get("following",{}).get("people",{}):
			if courtship(home.following.people[who])=="romance" and who!=resident:
				list.append({"owner":id,"other":npc_key(game,who),"kind":"dating","name":who})
	return list

static func find(game, key: String) -> Dictionary:
	for agreement: Dictionary in agreements(game):
		if player_key(agreement.owner)==key or agreement.other==key: return agreement
	return {}

static func current(game) -> Dictionary:
	return find(game,player_key(game.persona_id()))

static func other_name(game, agreement: Dictionary) -> String:
	if agreement.is_empty(): return ""
	return agreement.name if agreement.owner==game.persona_id() else player_name(game,agreement.owner)

static func reserved_club(game) -> bool:
	var club := find(game,FAMILY)
	return not club.is_empty() and club.owner!=game.persona_id()

static func may_court(game, who: String) -> bool:
	var me := player_key(game.persona_id())
	var them := npc_key(game,who)
	if me==them: return false
	var mine := find(game,me)
	if not mine.is_empty(): return mine.kind=="dating" and mine.other==them and mine.owner==game.persona_id()
	return find(game,them).is_empty()

static func describe(game, agreement: Dictionary) -> String:
	if agreement.is_empty(): return ""
	var who := player_name(game,agreement.owner)
	match agreement.kind:
		"family":
			if agreement.pending: return "The owners have promised the third key to %s. The private gallery is reserved." % who
			return "%s has the third key to the rooms above the Asylum. The owners keep the private table for their household." % who
		"home": return "%s and %s live together at the harbour flats." % [who,agreement.name]
	return "%s and %s are seeing each other." % [who,agreement.name]

# Pre-exclusivity saves could assign the same person to multiple homes.
# Honour a completed Embrace first, then an accepted Embrace, a home, a date.
# Within a tier prefer the active career, then a stable ID irrespective of load order.
static func reconcile_legacy(game) -> void:
	for home: Dictionary in game.profile.get("apartments",{}).values():
		var people: Dictionary = home.get("following",{}).get("people",{})
		for who: String in game.Following.Supporters.FANS:
			var person: Dictionary = people.get(who,{})
			var old: String = person.get("bond","")
			if old not in ["romance","friend","professional"]: continue
			person.get_or_add("courtship",old)
			# Earlier dating could overwrite invitations and decisions to step
			# back. Keep recorded gifts and accounts without booking new visits.
			person.bond = "retired" if person.has("gift") else "cordial"
		var record: Dictionary=home.get("household",{})
		if record.has("departed") and not record.has("former_partners"):
			var keys := {}
			for who in record.departed: keys[npc_key(game,who)]=true
			record.former_partners=keys
		if record.has("resident") and record.has("moved") and game.Asylum.household_turned(home) and not record.has("uneasy_nights"):
			record.uneasy_nights=clampi(int(home.night)-int(record.moved),0,1)
	var claims := agreements(game)
	claims.sort_custom(func(a: Dictionary,b: Dictionary):
		var ranks := {"family":0,"home":2,"dating":3}
		var left: int = 1 if a.get("pending",false) else ranks[a.kind]
		var right: int = 1 if b.get("pending",false) else ranks[b.kind]
		if left!=right: return left<right
		if a.owner!=b.owner:
			if a.owner==game.persona_id(): return true
			if b.owner==game.persona_id(): return false
			return a.owner<b.owner
		return a.name<b.name)
	var occupied := {}
	for claim: Dictionary in claims:
		var owner := player_key(claim.owner)
		if not occupied.has(owner) and not occupied.has(claim.other):
			occupied[owner]=true
			occupied[claim.other]=true
			continue
		var home: Dictionary=game.profile.apartments[claim.owner]
		match claim.kind:
			"family":
				var club: Dictionary=home.asylum
				# In conflicting old saves, preserve a witnessed awakening. A promise in the lift is still mortal.
				if int(club.get("film",-1))>=2 and club.get("chosen","") in game.Asylum.SISTERS:
					club.sire=club.chosen
				if game.Asylum.household_turned(home):
					club.estranged=true
					club.get("items",[]).erase("The third proprietor’s key")
					club.erase("bill")
				club.erase("film")
				club.erase("chosen")
			"home":
				home.household.erase("resident")
				home.household.erase("moved")
				home.household.get_or_add("separations",{})[claim.name]=claim.name+" returned the spare key."
		var old_date: Dictionary=home.get("following",{}).get("people",{}).get(claim.name,{})
		if courtship(old_date)=="romance": set_courtship(game,claim.name,old_date,"friend")
