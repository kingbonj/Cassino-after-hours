extends RefCounted

const Furniture = preload("res://scripts/table_furniture.gd")
const Journeys = preload("res://scripts/journeys.gd")

# Only playable rooms belong in this catalogue. Display choices never confer access in a career.
static var catalogue := {}

# Match art leaves the foreground free for the playable furniture. Venue visits
# and conversations still use their furnished illustrations.
const MATCH_BACKDROPS := {
	"res://assets/generated/venue_billiards.png":"res://assets/art/table_rooms/venue_billiards.png",
	"res://assets/art/asylum_private.png":"res://assets/art/table_rooms/asylum_private.png",
}

static func room(title: String, path: String, table: String, type: String) -> Dictionary:
	return {"name":title, "path":MATCH_BACKDROPS.get(path,path), "table":table, "type":type}

static func rooms(game) -> Dictionary:
	if not catalogue.is_empty(): return catalogue
	for chapter in game.content.chapters:
		for venue in chapter.venues:
			catalogue[venue.id] = room(venue.name,"res://assets/generated/venue_%s.png" % venue.id,venue.id,venue.type)
	for entry: Dictionary in game.Ladder.sheets():
		if entry.has("room"):
			var id: String = entry.venue
			catalogue[id] = room(entry.room.name,"res://assets/generated/venue_%s.png" % id,id,entry.room.type)
	for i in game.Circuit.ROOMS.size():
		var id := "private_%d" % i
		catalogue[id] = room(game.Circuit.ROOMS[i][0],"res://assets/art/rooms/%s.png" % id,game.Circuit.DISTRICTS[i][0],"Private room")
	for host in game.Circuit.ANNEXES:
		var id := "annex_" + str(host)
		catalogue[id] = room(game.Circuit.ANNEXES[host][0],"res://assets/art/rooms/%s.png" % id,host,"Private annex")
	for id in game.Town.sites:
		var site: Dictionary = game.Town.sites[id]
		catalogue["town_" + str(id)] = room(site.name,game.Town.art(id),"penthouse" if id == "ward" else site.street,"Harbour venue")
	catalogue["asylum_rail"] = room("The Asylum",game.Asylum.CLUB,"host","Dance floor")
	catalogue["asylum_gallery"] = room("The Asylum Gallery",game.Asylum.PRIVATE,"host","Private gallery")
	catalogue["apartment"] = room("Your apartment","res://assets/art/apartment.png","cellar","Home table")
	catalogue["asylum_suite"] = room("Above the Asylum",game.Asylum.SUITE,"host","Home table")
	catalogue["service_stair"] = room("The Keeper’s Stair","res://assets/art/keeper_stair.png","vault","Beneath the quay")
	catalogue["tide_observatory"] = room("The Tide Observatory","res://assets/art/tide_clock.png","host","Observatory")
	return catalogue

static func resolve(game) -> Dictionary:
	if game.Festivals.is_fixture(game):
		var id: String = game.state.house.festival.id
		var festival: Dictionary = game.Festivals.catalogue()[id]
		return {"name":festival.name,"path":game.Festivals.backdrop(id,"interior"),
			"table":festival.table,"type":"Festival Cassino","felt":festival.felt}
	var venue: Dictionary = game.venue()
	var choices := rooms(game)
	if game.Ladder.at_asylum(game): return choices.asylum_gallery.merged({"name":venue.name,"felt":""},true)
	if game.Ladder.at_tide(game): return choices.tide_observatory.merged({"felt":"#113d40"},true)
	var look: Dictionary = choices[venue.id].duplicate()
	var duel: Dictionary = game.state.get("visitor_duel",{})
	var overrides: Dictionary = {}
	if game.is_classic():
		overrides = game.state.get("house",{}).get("table_appearance",{})
	else:
		overrides = venue.get("table_appearance",{}).duplicate()
		if duel.has("room") or duel.has("friendly") or duel.has("town") or duel.has("local_town") or duel.has("asylum") or duel.get("club_challenge",false) or duel.get("from_home",false) or duel.get("tide",-1) >= 2:
			var route := Journeys.destination(game)
			if not route.interior.is_empty(): look.path = MATCH_BACKDROPS.get(route.interior,route.interior)
			look.name = route.name
		look.table = Furniture.style(venue.id,duel)
		overrides.merge(duel.get("table_appearance",{}),true)
	return apply_overrides(look,choices,overrides)

static func apply_overrides(look: Dictionary, choices: Dictionary, overrides: Dictionary) -> Dictionary:
	if choices.has(overrides.get("venue","")):
		look = choices[overrides.venue].duplicate()
	if Furniture.STYLES.has(overrides.get("table","")): look.table = overrides.table
	look.felt = Furniture.normalise_hex(overrides.get("felt",""))
	return look
