class_name CharacterArt
extends RefCounted

const PORTRAIT_SIZE := Vector2(52,52)
const REGISTRATION_PORTRAIT_SIZE := Vector2(128,128)
const Generated = preload("res://scripts/generated_art.gd")
const FestivalData = preload("res://data/festivals.json")
const FestivalPortraits = preload("res://data/avatar_art.json")
const Speech = preload("res://scripts/spoken_text.gd")
var identities: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/character_art.json"))
var generated: GeneratedArt

func _init(catalog: GeneratedArt = null) -> void:
	generated = catalog if catalog != null else Generated.new()

static var standing_regions: Dictionary
static var standing_cache := {}
static var festival_actors := festival_roster()
static var festival_overrides: GeneratedArt
const STRANGER_ART = "res://assets/art/ladder_tide/stranger.png"
const SUPPORTING_PORTRAITS = "res://assets/art/standing/open_seat_supporting_portraits.png"
const SUPPORTING_CAST := [
	"Clerk","Child","Young competitor","Festival spectator",
	"Second spectator","Passenger","Second passenger","New player"
]

static func clipped_portrait(path: String, area: Rect2) -> AtlasTexture:
	var crop := AtlasTexture.new()
	crop.atlas = load(path)
	crop.region = area
	crop.filter_clip = true
	return crop

static func festival_roster() -> Dictionary:
	var actors := {}
	for id: String in FestivalData.data:
		var event: Dictionary = FestivalData.data[id]
		for group: String in ["cast","reserves"]:
			var people: Array = event.get(group,[])
			for index in people.size():
				var cell: int = [0,3,2,1][index] if id == "big_top" else index
				var artwork: String = event.get("cast_art","cast") if group == "cast" else group
				actors[people[index].name] = {"id": id,"artwork": artwork,"cell": cell}
	return actors

static func festival_portrait(id: String, actor: String) -> Texture2D:
	var slot: Dictionary = festival_actors.get(actor,{})
	if slot.get("id","") != id or slot.is_empty(): return null
	var key := "portrait_"+actor
	if FestivalPortraits.data.has(key):
		if festival_overrides == null: festival_overrides = Generated.new()
		return festival_overrides.texture(key)
	var sheet: Texture2D = load("res://assets/art/festivals/%s_%s.png" % [id,slot.artwork])
	var cell: int = slot.cell
	var extent := sheet.get_size()/2
	var crop := AtlasTexture.new()
	crop.atlas = sheet
	crop.region = Rect2(Vector2(cell%2,floori(cell/2.0))*extent+Vector2.ONE*3,extent-Vector2.ONE*6)
	crop.filter_clip = true
	return crop

static func actor_key(actor: String) -> String:
	return Speech.actor_key(actor)

func standing(actor: String) -> Texture2D:
	actor = actor_key(actor)
	if actor == "The Stranger": return clipped_portrait(STRANGER_ART,Rect2(192,0,646,1536))
	if standing_regions.is_empty():
		standing_regions = JSON.parse_string(FileAccess.get_file_as_string("res://data/standing_art.json"))
	if not standing_regions.has(actor): return null
	var cached: AtlasTexture = standing_cache[actor].get_ref() if standing_cache.has(actor) else null
	if cached: return cached
	var spec: Array = standing_regions[actor]
	var tile := AtlasTexture.new()
	tile.atlas = load("res://assets/art/standing/"+str(spec[0])+".png")
	tile.region = Rect2(spec[1],spec[2],spec[3],spec[4])
	tile.filter_clip = true
	standing_cache[actor] = weakref(tile)
	return tile

func player_standing(slot: int) -> Texture2D:
	var figure := standing("@player/"+str(slot))
	return figure if figure else standing("@player/default")

func texture(actor: String, pose: String) -> Texture2D:
	actor = actor_key(actor)
	if pose == "portrait":
		if actor == "The Stranger": return clipped_portrait(STRANGER_ART,Rect2(368,0,302,302))
		if actor == "Cthulhu": return clipped_portrait("res://assets/art/standing/dialogue_57_0.png",Rect2(280,0,650,650))
		var support := SUPPORTING_CAST.find(actor)
		if support >= 0:
			var portrait := AtlasTexture.new()
			portrait.atlas = load(SUPPORTING_PORTRAITS)
			var cell := Vector2i(portrait.atlas.get_size()) / Vector2i(4,2)
			var origin := Vector2i(support%4,floori(support/4.0))*cell
			portrait.region = Rect2(origin,cell)
			portrait.filter_clip = true
			return portrait
		var special := generated.texture("portrait_"+actor)
		if special: return special
		if festival_actors.has(actor): return festival_portrait(festival_actors[actor].id,actor)
	if actor in ["Jeanette Voerman","Therese Voerman"]:
		return standing(actor)
	var guests := ["Nikola Tesla","H. P. Lovecraft","Jeanette Voerman","Therese Voerman"]
	var index := guests.find(actor)
	if index >= 0:
		var tile := AtlasTexture.new()
		tile.atlas = preload("res://assets/art/guest_dialogue.png")
		var cell := tile.atlas.get_size() / 2
		tile.region = Rect2(Vector2(index % 2, floori(index/2.0))*cell,cell)
		if pose == "portrait":
			tile.region = Rect2(tile.region.position + cell * Vector2(.18,0),cell * .65)
		tile.filter_clip = true
		return tile
	var id: String = identities.get(actor, "")
	if id.is_empty():
		return null
	return generated.texture(pose + "_" + id)
